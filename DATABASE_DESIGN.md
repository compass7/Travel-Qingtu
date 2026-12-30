# 晴途 QingTu · 后端数据库与数据表详细设计文档

| 项目 | 内容 |
| :--- | :--- |
| 文档版本 | v1.1（业务全链路复查对齐版） |
| 日期 | 2026-12-16 |
| 数据库引擎 | PostgreSQL 16（托管实例，MVP 阶段 PG-Only，不引入 Redis） |
| ORM 与迁移 | SQLAlchemy 2.0 (async) + `asyncpg` + Alembic |
| 参考真相源 | [PRD.md](./PRD.md) · [TECH_SPEC.md](./TECH_SPEC.md) · [ARCHITECTURE.md](./ARCHITECTURE.md) · [contracts/openapi.json](./contracts/openapi.json) · [contracts/realtime-events.schema.json](./contracts/realtime-events.schema.json) · [server/AGENTS.md](./server/AGENTS.md) |
| 配套可视化图 | [database-schema.html](./database-schema.html)（交互式表结构图与 ER 关系图，浏览器直接打开） |

---

## 1. 设计目标与核心原则

晴途（QingTu）后端采用 **PG-Only（MVP 单数据库）** 极简无状态架构，由 PostgreSQL 16 一体化承担**核心业务关系存储、半结构化 JSONB 扩展、POI 外部结果缓存、无锁原子日限额计数、异步任务状态与 AI 改写撤销快照**六大职责。

### 1.1 七大设计铁律

1. **关系表与 JSONB 混合建模**：
   - 高频单点写、事务重排、聚合统计的核心实体（`users`、`trips`、`trip_days`、`trip_nodes`）采用严格范式化关系表；
   - 结构易变、无需建字段级索引的数据（节点备选 `alternatives`、高德 `poi_cache.payload`、撤销快照 `snapshot_payload`、埋点 `events.props`）使用 `JSONB`。
2. **全局数据类型规范**：
   - **业务主键**：统一 `uuid DEFAULT gen_random_uuid()`（高频日志型流水表 `ai_calls`、`events` 使用 `bigint GENERATED ALWAYS AS IDENTITY` / `bigserial` 降低索引膨胀）。
   - **金额字段**：统一整数人民币元（`integer`，非负 `CHECK >= 0`），严禁浮点数。
   - **时间字段**：统一 `timestamptz`（ISO-8601 UTC）；行程出发日期用 `date`；节点时间用 `time`（`HH:MM`）。
   - **字符串**：PostgreSQL 中统一使用 `text` + 业务级 `CHECK` 约束（与 `varchar(n)` 性能等价且迁移更友好）。
3. **无状态与多 Worker 安全**：
   - 生产环境运行 `Uvicorn --workers 2`，因此 **AI 追问撤销（`undo_token`）**、**生成任务进度** 与 **SSE 事件流（`Last-Event-ID`）** 均必须落库持久化，严禁仅存于进程内存。
   - **相较 `TECH_SPEC.md` 第 8 节基线 10 表的 2 项关键补全**：
     1. 新增 **`trip_edit_snapshots`**，持久化 `POST /v1/trips/{id}/ai-edit` 签发的 `undo_token` 与改写前当天快照，保障多 Worker 下 `POST /v1/trips/{id}/undo` 可靠回滚；
     2. 新增 **`generation_job_events`**，持久化 SSE 递增事件流（`stage` / `day_ready` / `done` / `error`），解决 2 Worker 无 Redis 下 `Last-Event-ID` 断线重连回放与跨 Worker 推送问题。
4. **并发控制与幂等内建**：
   - 乐观锁：`trips.version` 配合请求头 `If-Match`，版本不匹配返回 `409 VERSION_CONFLICT`。
   - 幂等防重：`generation_jobs` 建立 `UNIQUE (user_id, idempotency_key)` 拦截重复生成。
   - 事务内调序：`trip_nodes` 建立 `UNIQUE (day_id, position) DEFERRABLE INITIALLY DEFERRED`。
   - 原子限额：`usage_counters` 通过单条 `INSERT ... ON CONFLICT DO UPDATE ... RETURNING count` 实现无锁计数。
5. **隐私最小化与合规清数**：
   - 语音原始音频**零落盘、零入库**（仅内存 WSS 转发）；
   - `refresh_tokens` 仅存单向哈希（`token_hash`），不存明文；
   - `ai_calls`、`events` 仅存脱敏元数据，不冗余存用户原话全文；
   - `DELETE /v1/me` 通过外键级联删除业务数据，同时对统计/埋点表做 `SET NULL` 匿名化处理。
6. **软删除与可恢复**：
   - `trips` 采用 `deleted_at` 软删除支持首页撤销（`POST /v1/trips/{id}/restore`），30 天后由定时清理任务物理清除。
7. **演进友好**：
   - `users.phone` 预留为 `NULL` 唯一列，支持 v1.1 匿名设备账号无缝绑定手机号；
   - 后续扩容引入 Redis 时，仅需将 `poi_cache` / `usage_counters` / SSE 广播迁移为 Redis，核心业务表零破坏性变更。

---

## 2. 数据库逻辑分域与全景 ER 图

12 张核心表按业务职责划分为 **4 个逻辑域**：

| 逻辑域 | 包含数据表 | 核心职责 |
| :--- | :--- | :--- |
| **A. 账号与认证域（Auth）** | `users`、`refresh_tokens` | 匿名设备注册登录、隐私协议授权留痕、JWT Refresh Token 轮换与吊销、v1.1 手机号绑定预留、账号注销 |
| **B. 行程核心域（Trips）** | `trips`、`trip_days`、`trip_nodes`、`trip_edit_snapshots` | 行程主数据与总花费、分天状态与单天重试、节点时间轴/片区/备选方案、乐观锁并发编辑、AI 局部改写撤销快照 |
| **C. AI 编排与缓存域（AI & Maps）** | `generation_jobs`、`generation_job_events`、`ai_calls`、`poi_cache` | 异步生成任务与幂等控制、跨 Worker SSE 事件持久化回放、LLM 全生命周期成本/质量观测、高德 POI 30 天缓存 |
| **D. 限流与埋点域（Quota & Analytics）** | `usage_counters`、`events` | 按用户×日×动作的原子限额计数（生成/改写/意图/ASR）、客户端批量行为埋点 |

### 2.1 全景实体关系图（Mermaid ER Diagram）

```mermaid
erDiagram
    users ||--o{ refresh_tokens : "1:N 持有刷新令牌"
    users ||--o{ trips : "1:N 拥有行程"
    users ||--o{ generation_jobs : "1:N 发起生成任务"
    users ||--o{ usage_counters : "1:N 每日限额计数"
    users ||--o{ ai_calls : "1:N 归因调用(注销置空)"
    users ||--o{ events : "1:N 行为埋点(注销置空)"

    trips ||--o{ trip_days : "1:N 包含日程"
    trips ||--o{ generation_jobs : "1:N 生成任务记录"
    trips ||--o{ trip_edit_snapshots : "1:N AI改写撤销快照"
    trips ||--o{ ai_calls : "1:N 行程全周期LLM调用"

    trip_days ||--o{ trip_nodes : "1:N 排期节点"
    trip_days ||--o{ trip_edit_snapshots : "1:N 当天改写前快照"

    generation_jobs ||--o{ generation_job_events : "1:N SSE事件流"
    generation_jobs ||--o{ ai_calls : "1:N 关联LLM调用明细"

    users {
        uuid id PK "默认 gen_random_uuid()"
        text device_id UK "设备唯一标识"
        text phone UK "v1.1 预留手机号"
        text consent_version "隐私协议同意版本"
        timestamptz consented_at "隐私协议同意时间"
        timestamptz created_at
        timestamptz deleted_at "软注销标记"
    }

    refresh_tokens {
        uuid id PK
        uuid user_id FK
        text token_hash UK "SHA-256 哈希"
        uuid replaced_by FK "轮换链指针(自引用)"
        timestamptz expires_at
        timestamptz revoked_at
        timestamptz created_at
    }

    trips {
        uuid id PK
        uuid user_id FK
        text destination "目的地"
        text city_code "高德城市编码"
        boolean is_domestic "是否国内(决定POI校验)"
        date start_date "出发日期(可空)"
        smallint days_count "1..10"
        text companions "同行人"
        text rhythm "节奏"
        integer budget "目标预算(CNY元)"
        integer total_cost "预估总花费(CNY元)"
        text_arr styles "兴趣标签数组"
        text_arr constraints "个性化约束数组"
        text tagline "行程一句话摘要"
        text input_source "voice|text"
        text raw_input "用户原话(<=1000字)"
        text status "generating|ready|failed"
        integer version "乐观锁版本号"
        timestamptz created_at
        timestamptz updated_at
        timestamptz deleted_at "软删除(30天可恢复)"
    }

    trip_days {
        uuid id PK
        uuid trip_id FK
        smallint day_num "1..10, UK(trip_id, day_num)"
        text title "当日主题"
        text area "当日核心片区"
        text pace_note "节奏说明"
        text distance_note "里程/动线说明"
        text status "pending|generating|ready|failed"
        text error_code "单天失败错误码"
        timestamptz created_at
        timestamptz updated_at
    }

    trip_nodes {
        uuid id PK
        uuid day_id FK
        integer position "排序位(可延迟唯一)"
        time start_time "开始时间 HH:MM"
        text category "sight|food|transit|stay"
        text title "节点名称"
        text area "所在片区"
        text description "亮点说明"
        integer duration_min "建议时长(分钟)"
        integer cost "参考花费(CNY元)"
        text transit_to_next "至下一站交通"
        boolean transit_estimated "交通耗时是否直线估算"
        text note "用户备注"
        text poi_id "高德 POI ID"
        double lat "纬度(-90..90)"
        double lng "经度(-180..180)"
        boolean verified "POI校验状态"
        boolean user_modified "用户手动修改保护锁"
        jsonb alternatives "1~3个同区域备选"
        timestamptz created_at
        timestamptz updated_at
    }

    trip_edit_snapshots {
        uuid id PK "即 undo_token"
        uuid trip_id FK
        uuid day_id FK
        integer base_version "改写前版本"
        integer applied_version "改写后版本"
        text instruction "用户追问指令"
        jsonb snapshot_payload "改写前当天完整节点快照"
        jsonb ops_payload "AI执行的ops数组"
        timestamptz used_at "已撤销时间"
        timestamptz expires_at "过期时间(24h)"
        timestamptz created_at
    }

    generation_jobs {
        uuid id PK
        uuid trip_id FK
        uuid user_id FK
        text status "running|succeeded|failed|canceled"
        text stage "outline|days|verify|transit|budget"
        text error_code "失败错误码"
        text idempotency_key "UK(user_id, key)"
        text prompt_version "如 gen_day@v1"
        timestamptz started_at
        timestamptz updated_at
        timestamptz finished_at
    }

    generation_job_events {
        bigint id PK "SSE 递增 Last-Event-ID"
        uuid job_id FK
        text event_type "stage|day_ready|done|error"
        jsonb payload "SSE 事件载荷"
        timestamptz created_at
    }

    ai_calls {
        bigint id PK "bigserial"
        uuid user_id FK "ON DELETE SET NULL"
        uuid trip_id FK "ON DELETE SET NULL"
        uuid job_id FK "ON DELETE SET NULL"
        text kind "intent|outline|day|edit"
        text provider "qwen|deepseek|fake"
        text model "具体模型名"
        text prompt_version "提示词版本"
        integer input_tokens
        integer output_tokens
        integer latency_ms
        smallint retries
        boolean ok
        text error_code
        timestamptz created_at
    }

    poi_cache {
        text city PK "城市名或编码"
        text query PK "归一化查询词"
        jsonb payload "高德POI标准结果"
        timestamptz expires_at "TTL 30天"
        timestamptz created_at
    }

    usage_counters {
        uuid user_id PK "FK users"
        date day PK "UTC+8 业务自然日"
        text kind PK "generate|ai_edit|intent|asr"
        integer count "原子递增计数"
        timestamptz updated_at
    }

    events {
        bigint id PK "bigserial"
        uuid user_id FK "ON DELETE SET NULL"
        text name "埋点事件名"
        jsonb props "事件属性"
        timestamptz created_at
    }
```

---

## 3. 逐表详细设计说明

### 3.1 账号与认证域（Auth）

#### 表 1：`users`（用户表）
承载 MVP 设备匿名账号，同时为 v1.1 手机号/微信一键登录预留平滑升级位。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | `gen_random_uuid()` | 用户全局唯一 ID |
| `device_id` | `text` | `NOT NULL, UNIQUE` | — | 客户端生成的设备标识（长度 8–128，对应 `DeviceAuthRequest.device_id`） |
| `phone` | `text` | `UNIQUE` | `NULL` | v1.1 手机号绑定预留（E.164 格式） |
| `consent_version` | `text` | `NULL` | `NULL` | 用户同意的隐私政策与用户协议版本号（国内合规留痕） |
| `consented_at` | `timestamptz` | `NULL` | `NULL` | 用户同意隐私政策时间（UTC） |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 注册时间（UTC） |
| `deleted_at` | `timestamptz` | `NULL` | `NULL` | 注销时间标记（`DELETE /v1/me` 执行物理清数前审计/缓冲用） |

- **索引**：主键索引 `users_pkey(id)`、唯一索引 `users_device_id_key(device_id)`、部分唯一索引 `users_phone_uk ON users(phone) WHERE phone IS NOT NULL`。

---

#### 表 2：`refresh_tokens`（刷新令牌表）
支撑 `POST /v1/auth/device` 与 `POST /v1/auth/refresh` 的 30 天 Refresh Token 轮换机制与重放检测。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | `gen_random_uuid()` | 令牌记录 ID |
| `user_id` | `uuid` | `NOT NULL, FK → users(id) ON DELETE CASCADE` | — | 所属用户 |
| `token_hash` | `text` | `NOT NULL, UNIQUE` | — | Refresh Token 的 SHA-256 十六进制哈希（绝不存明文） |
| `replaced_by` | `uuid` | `NULL, FK → refresh_tokens(id) ON DELETE SET NULL` | `NULL` | 轮换后的新令牌 ID，用于检测旧令牌重放攻击 |
| `expires_at` | `timestamptz` | `NOT NULL` | — | 过期时间（签发后 30 天） |
| `revoked_at` | `timestamptz` | `NULL` | `NULL` | 吊销时间（轮换或登出时写入） |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 签发时间 |

- **索引**：
  - `refresh_tokens_token_hash_uk UNIQUE (token_hash)`（刷新时按哈希精确命中）
  - `refresh_tokens_user_active_idx ON refresh_tokens(user_id, expires_at) WHERE revoked_at IS NULL`（批量吊销与清理过期令牌）

---

### 3.2 行程核心域（Trips）

#### 表 3：`trips`（行程主表）
对应 `TripSummary` 与 `TripDetail` 顶层字段，承载用户旅行需求元数据、生成状态、乐观锁版本与软删除状态。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | `gen_random_uuid()` | 行程 ID |
| `user_id` | `uuid` | `NOT NULL, FK → users(id) ON DELETE CASCADE` | — | 归属用户 |
| `destination` | `text` | `NOT NULL` | — | 目的地名称（如"日本 · 冲绳"、"云南 · 大理"） |
| `city_code` | `text` | `NULL` | `NULL` | 高德地理编码规整后的城市代码（海外可为空） |
| `is_domestic` | `boolean` | `NOT NULL` | `true` | 是否国内目的地（决定是否走高德 POI 校验或海外提示"AI 推荐，请核实"） |
| `start_date` | `date` | `NULL` | `NULL` | 出发日期（用户未指定时可空） |
| `days_count` | `smallint` | `NOT NULL, CHECK (days_count BETWEEN 1 AND 10)` | — | 行程天数（1–10 天） |
| `companions` | `text` | `NOT NULL` | — | 同行人（如"情侣双人"、"独自出行"、"亲子家庭"） |
| `rhythm` | `text` | `NOT NULL` | — | 行程节奏（如"松弛慢游"、"充实打卡"） |
| `budget` | `integer` | `NOT NULL, CHECK (budget >= 0)` | — | 目标预算（整数人民币元） |
| `total_cost` | `integer` | `NOT NULL, CHECK (total_cost >= 0)` | `0` | 当前行程预估总花费（整数人民币元，节点变动同事务维护，加速首页卡片与 `sseDoneEvent`） |
| `styles` | `text[]` | `NOT NULL` | `'{}'` | 兴趣风格标签数组（如 `{"自然风光","咖啡逛店"}`） |
| `constraints` | `text[]` | `NOT NULL` | `'{}'` | 个性化硬约束数组（如 `{"不想早起","少步行"}`） |
| `tagline` | `text` | `NULL` | `NULL` | AI 生成的一句话行程亮点摘要 |
| `input_source` | `text` | `NOT NULL, CHECK (input_source IN ('voice', 'text'))` | — | 原始输入来源（语音 / 文字） |
| `raw_input` | `text` | `NULL, CHECK (raw_input IS NULL OR char_length(raw_input) <= 1000)` | `NULL` | 用户原始输入文本或 ASR 最终转写文本 |
| `status` | `text` | `NOT NULL, CHECK (status IN ('generating', 'ready', 'failed'))` | `'generating'` | 行程状态 |
| `version` | `integer` | `NOT NULL, CHECK (version >= 1)` | `1` | 乐观锁版本号（每次行程/节点变更原子 `+1`） |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 创建时间 |
| `updated_at` | `timestamptz` | `NOT NULL` | `now()` | 最后更新时间 |
| `deleted_at` | `timestamptz` | `NULL` | `NULL` | 软删除时间（非空表示已删除，30 天后物理清理） |

- **索引**：
  - `trips_user_created_idx ON trips(user_id, created_at DESC) WHERE deleted_at IS NULL`（首页 `GET /v1/trips` 活跃行程倒序列表）
  - `trips_deleted_purge_idx ON trips(deleted_at) WHERE deleted_at IS NOT NULL`（30 天软删除定时物理清理任务）

---

#### 表 4：`trip_days`（分天日程表）
对应 `TripDay`，与 `trips` 为 1:N 关系。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | `gen_random_uuid()` | 日程 ID |
| `trip_id` | `uuid` | `NOT NULL, FK → trips(id) ON DELETE CASCADE` | — | 所属行程 |
| `day_num` | `smallint` | `NOT NULL, CHECK (day_num BETWEEN 1 AND 10)` | — | 第几天（从 1 开始） |
| `title` | `text` | `NOT NULL` | — | 当日主题（如"那霸初见与海边日落"） |
| `area` | `text` | `NULL` | `NULL` | 大纲规划出的当日核心片区（用于单天重试与局部改写上下文） |
| `pace_note` | `text` | `NULL` | `NULL` | 当日节奏说明（如"10:30 起床出发，步行少"） |
| `distance_note` | `text` | `NULL` | `NULL` | 当日总里程与动线说明（用于 08 路线总览页） |
| `status` | `text` | `NOT NULL, CHECK (status IN ('pending', 'generating', 'ready', 'failed'))` | `'ready'` | 当天生成状态（支撑 `TECH_SPEC.md` 5.3/R2 单天失败标记与独立重试） |
| `error_code` | `text` | `NULL` | `NULL` | 单天生成失败时的错误码 |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 创建时间 |
| `updated_at` | `timestamptz` | `NOT NULL` | `now()` | 更新时间 |

- **约束与索引**：
  - `trip_days_trip_day_uk UNIQUE (trip_id, day_num)`（天然覆盖按 `trip_id` 查询并按 `day_num` 排序，同时支撑 `GET /v1/jobs/{id}` 快速查询 `completed_days`）

---

#### 表 5：`trip_nodes`（行程节点表）
对应 `TripNode`，是前端 07 详情页时间轴与 08 路线预算页的核心数据载体。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | `gen_random_uuid()` | 节点 ID |
| `day_id` | `uuid` | `NOT NULL, FK → trip_days(id) ON DELETE CASCADE` | — | 所属日程 |
| `position` | `integer` | `NOT NULL, CHECK (position >= 0)` | — | 当天内排序序号（从 0 或 1 递增） |
| `start_time` | `time` | `NOT NULL` | — | 计划开始时间（`HH:MM`） |
| `category` | `text` | `NOT NULL, CHECK (category IN ('sight', 'food', 'transit', 'stay'))` | — | 节点类型：景点 / 美食 / 交通 / 住宿 |
| `title` | `text` | `NOT NULL` | — | 节点名称 |
| `area` | `text` | `NULL` | `NULL` | 所在片区（对应 `NodeDraft.area`，用于 POI 检索限定与顺路排序） |
| `description` | `text` | `NULL` | `NULL` | 亮点介绍 |
| `duration_min` | `integer` | `NULL, CHECK (duration_min IS NULL OR duration_min >= 0)` | `NULL` | 建议游玩/停留时长（分钟） |
| `cost` | `integer` | `NOT NULL, CHECK (cost >= 0)` | `0` | 预估参考花费（整数人民币元） |
| `transit_to_next` | `text` | `NULL` | `NULL` | 到下一节点的交通衔接说明（如"步行 12 分钟"） |
| `transit_estimated` | `boolean` | `NOT NULL` | `false` | 交通耗时是否为高德路径规划失败后的直线距离估算值（UI 标注"估算"） |
| `note` | `text` | `NULL` | `NULL` | 用户自定义备注 |
| `poi_id` | `text` | `NULL` | `NULL` | 高德标准 POI ID（未命中或海外为空） |
| `lat` | `double precision` | `NULL, CHECK (lat IS NULL OR lat BETWEEN -90 AND 90)` | `NULL` | 纬度（WGS84/GCJ02 统一口径，高德返回 GCJ02） |
| `lng` | `double precision` | `NULL, CHECK (lng IS NULL OR lng BETWEEN -180 AND 180)` | `NULL` | 经度 |
| `verified` | `boolean` | `NOT NULL` | `false` | 是否通过高德 POI 真实性校验 |
| `user_modified` | `boolean` | `NOT NULL` | `false` | 用户手动编辑标记（AI 局部改写时默认保护，不被随意替换/删除） |
| `alternatives` | `jsonb` | `NOT NULL` | `'[]'::jsonb` | 1–3 个同区域备选方案（结构见第 4 节 JSONB 规范） |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 创建时间 |
| `updated_at` | `timestamptz` | `NOT NULL` | `now()` | 更新时间 |

- **约束与索引**：
  - `trip_nodes_day_position_uk UNIQUE (day_id, position) DEFERRABLE INITIALLY DEFERRED`（单事务批量调序不产生中间态冲突，且天然覆盖 `WHERE day_id = ? ORDER BY position` 查询）
  - **业务不变量（服务层事务强校验）**：删除节点（`DELETE /v1/trips/{id}/nodes/{nodeId}`）或 AI 局部改写（`remove_node`）前，必须保证当天至少保留 **1 个节点**（PRD F-07-11）。

---

#### 表 6：`trip_edit_snapshots`（AI 追问改写撤销快照表 — 契约补全表）
> **新增原因**：`contracts/openapi.json` 定义了 `POST /v1/trips/{id}/ai-edit` 返回 `undo_token` 及 `POST /v1/trips/{id}/undo` 消费该令牌回滚。在 MVP **PG-Only + 多 Uvicorn Worker 无状态**架构下，必须将撤销快照持久化到 PostgreSQL，避免 Worker 切换或重启导致撤销失效。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | `gen_random_uuid()` | 快照 ID（直接作为或签名生成 `undo_token`） |
| `trip_id` | `uuid` | `NOT NULL, FK → trips(id) ON DELETE CASCADE` | — | 所属行程 |
| `day_id` | `uuid` | `NOT NULL, FK → trip_days(id) ON DELETE CASCADE` | — | 被改写的目标日程 |
| `base_version` | `integer` | `NOT NULL` | — | AI 改写前的 `trips.version` |
| `applied_version` | `integer` | `NOT NULL` | — | AI 改写成功后的 `trips.version`（`base_version + 1`） |
| `instruction` | `text` | `NOT NULL` | — | 触发改写的追问指令（≤500 字） |
| `snapshot_payload` | `jsonb` | `NOT NULL` | — | 改写前该天 `trip_days` 与全部 `trip_nodes` 的完整快照（结构见第 4 节） |
| `ops_payload` | `jsonb` | `NOT NULL` | `'[]'::jsonb` | 本次 AI 工具调用执行的 `ops[]` 列表（便于审计与评测） |
| `used_at` | `timestamptz` | `NULL` | `NULL` | 撤销消费时间（非空则不可重复撤销） |
| `expires_at` | `timestamptz` | `NOT NULL` | `now() + interval '24 hours'` | 快照过期时间（默认 24 小时后可清理） |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 创建时间 |

- **索引**：
  - `trip_edit_snapshots_trip_idx ON trip_edit_snapshots(trip_id, created_at DESC)`
  - `trip_edit_snapshots_expires_idx ON trip_edit_snapshots(expires_at)`（定时清理过期快照）

---

### 3.3 AI 编排与缓存域（AI & Maps）

#### 表 7：`generation_jobs`（行程生成任务表）
追踪异步行程生成流水线状态，支撑 `POST /v1/trips/generate` 幂等防重、`GET /v1/jobs/{id}` 断线补偿轮询与 `POST /v1/jobs/{id}/cancel` 取消操作。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | `gen_random_uuid()` | 任务 ID（`job_id`） |
| `trip_id` | `uuid` | `NOT NULL, FK → trips(id) ON DELETE CASCADE` | — | 关联行程 ID |
| `user_id` | `uuid` | `NOT NULL, FK → users(id) ON DELETE CASCADE` | — | 发起用户 ID |
| `status` | `text` | `NOT NULL, CHECK (status IN ('running', 'succeeded', 'failed', 'canceled'))` | `'running'` | 任务状态 |
| `stage` | `text` | `NULL, CHECK (stage IS NULL OR stage IN ('outline', 'days', 'verify', 'transit', 'budget'))` | `NULL` | 当前所处阶段（与 `realtime-events.schema.json` 严格对齐） |
| `error_code` | `text` | `NULL` | `NULL` | 失败时的统一错误码（如 `LLM_TIMEOUT`、`CONTENT_BLOCKED`） |
| `idempotency_key` | `text` | `NOT NULL` | — | 请求头 `Idempotency-Key`（长度 8–128） |
| `prompt_version` | `text` | `NULL` | `NULL` | 本次生成使用的主提示词版本（如 `gen_day@v1`） |
| `started_at` | `timestamptz` | `NOT NULL` | `now()` | 任务开始时间 |
| `updated_at` | `timestamptz` | `NOT NULL` | `now()` | 最近阶段心跳更新时间（用于识别僵死任务） |
| `finished_at` | `timestamptz` | `NULL` | `NULL` | 任务结束时间（成功/失败/取消） |

- **约束与索引**：
  - `generation_jobs_user_idem_uk UNIQUE (user_id, idempotency_key)`（强幂等防重：同一用户相同 `Idempotency-Key` 直接返回已有 `{job_id, trip_id}`）
  - `generation_jobs_trip_idx ON generation_jobs(trip_id)`
  - `generation_jobs_running_idx ON generation_jobs(status, updated_at) WHERE status = 'running'`（超时/异常重启后的僵死任务巡检）

---

#### 表 8：`generation_job_events`（生成任务 SSE 事件流表 — 多 Worker 补全表）
> **新增原因**：生产环境运行 2 个 Uvicorn Worker 且无 Redis（`TECH_SPEC.md` 11.2），若 SSE 事件仅存进程内存，`POST /v1/trips/generate` 与 `GET /v1/jobs/{id}/events`（或断线重连携带 `Last-Event-ID`）落到不同 Worker 时将丢失事件。本表以自增 `id` 作为标准 SSE `Event ID`，实现跨 Worker 无状态推送与精准断点回放。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `bigint` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` | — | 全局单调递增事件 ID（直接映射 SSE `id:` 与 `Last-Event-ID`） |
| `job_id` | `uuid` | `NOT NULL, FK → generation_jobs(id) ON DELETE CASCADE` | — | 所属生成任务 ID |
| `event_type` | `text` | `NOT NULL, CHECK (event_type IN ('stage', 'day_ready', 'done', 'error'))` | — | SSE 事件类型（严格对齐 `realtime-events.schema.json`） |
| `payload` | `jsonb` | `NOT NULL` | — | SSE 事件 JSON 载荷 |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 事件产生时间（UTC） |

- **索引**：`generation_job_events_job_id_idx ON generation_job_events(job_id, id)`（按 `job_id` 与 `id > Last-Event-ID` 顺序扫描回放）。

---

#### 表 9：`ai_calls`（大模型调用明细表）
记录每次 LLM 调用的成本与质量观测指标，用于成本核算、评测集回归与主备切换监控。**严格不存用户原话与模型完整输出。**

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `bigint` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` | — | 自增主键 |
| `user_id` | `uuid` | `NULL, FK → users(id) ON DELETE SET NULL` | `NULL` | 归属用户（注销后置空保留成本统计） |
| `trip_id` | `uuid` | `NULL, FK → trips(id) ON DELETE SET NULL` | `NULL` | 关联行程 ID（覆盖 `edit` 追问改写，支持按行程汇总全生命周期成本） |
| `job_id` | `uuid` | `NULL, FK → generation_jobs(id) ON DELETE SET NULL` | `NULL` | 关联生成任务（意图解析与局部改写时可为空） |
| `kind` | `text` | `NOT NULL, CHECK (kind IN ('intent', 'outline', 'day', 'edit'))` | — | 调用类别：意图解析 / 大纲 / 分天生成 / 局部改写 |
| `provider` | `text` | `NOT NULL` | — | 厂商标识（如 `qwen`、`deepseek`、`fake`） |
| `model` | `text` | `NOT NULL` | — | 具体模型标识（来自配置变量） |
| `prompt_version` | `text` | `NULL` | `NULL` | 提示词版本号（如 `intent@v1`、`gen_day@v1`） |
| `input_tokens` | `integer` | `NULL, CHECK (input_tokens IS NULL OR input_tokens >= 0)` | `NULL` | 输入 Token 数 |
| `output_tokens` | `integer` | `NULL, CHECK (output_tokens IS NULL OR output_tokens >= 0)` | `NULL` | 输出 Token 数 |
| `latency_ms` | `integer` | `NULL, CHECK (latency_ms IS NULL OR latency_ms >= 0)` | `NULL` | 单次调用耗时（毫秒） |
| `retries` | `smallint` | `NOT NULL, CHECK (retries >= 0)` | `0` | 重试次数（含 Schema 纠错重试与网络重试） |
| `ok` | `boolean` | `NOT NULL` | — | 是否成功 |
| `error_code` | `text` | `NULL` | `NULL` | 失败错误码（如 `LLM_TIMEOUT`、`LLM_INVALID_OUTPUT`） |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 调用发生时间 |

- **索引**：
  - `ai_calls_created_idx ON ai_calls(created_at DESC)`（按日/周统计 Token 成本与成功率）
  - `ai_calls_job_idx ON ai_calls(job_id) WHERE job_id IS NOT NULL`（按单次生成任务聚合总耗时与总成本）
  - `ai_calls_kind_model_idx ON ai_calls(kind, model, created_at DESC)`（模型档位与提示词版本回归对比）

---

#### 表 10：`poi_cache`（高德 POI 缓存表）
缓存高德 Web 服务 API 地点校验结果（TTL 30 天），降低外部 API 成本与 QPS 压力，加速热门城市行程生成。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `city` | `text` | `PRIMARY KEY (组合)` | — | 规整后的城市名或 `city_code` |
| `query` | `text` | `PRIMARY KEY (组合)` | — | 归一化检索词（去首尾空格、小写） |
| `payload` | `jsonb` | `NOT NULL` | — | 缓存的标准 POI 结果（含 `poi_id`、标准名、经纬度、地址、命中标记；结构见第 4 节） |
| `expires_at` | `timestamptz` | `NOT NULL` | — | 过期时间（写入时设为 `now() + interval '30 days'`） |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 缓存写入/刷新时间 |

- **索引**：
  - 复合主键 `poi_cache_pkey (city, query)`
  - `poi_cache_expires_idx ON poi_cache(expires_at)`（定时清理过期缓存记录）

---

### 3.4 限流与埋点域（Quota & Analytics）

#### 表 11：`usage_counters`（用户日限额计数表）
以纯 PostgreSQL 原子 Upsert 承载每用户每日各核心动作的调用配额（生成 5 次/日、AI 改写 30 次/日、意图解析 100 次/日、ASR 录音 30 次/日）。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `user_id` | `uuid` | `PRIMARY KEY (组合), FK → users(id) ON DELETE CASCADE` | — | 用户 ID |
| `day` | `date` | `PRIMARY KEY (组合)` | — | 业务自然日（建议统一按 `Asia/Shanghai` 统计） |
| `kind` | `text` | `PRIMARY KEY (组合), CHECK (kind IN ('generate', 'ai_edit', 'intent', 'asr'))` | — | 限额动作类别（**补全 `asr`** 以对齐 `TECH_SPEC.md` 9.4） |
| `count` | `integer` | `NOT NULL, CHECK (count >= 0)` | `0` | 当日已消耗次数 |
| `updated_at` | `timestamptz` | `NOT NULL` | `now()` | 最近一次递增时间 |

- **索引**：复合主键 `usage_counters_pkey (user_id, day, kind)`；清理历史计数可建 `usage_counters_day_idx ON usage_counters(day)`（保留 90 天）。

---

#### 表 12：`events`（产品埋点事件表）
承接 `POST /v1/events` 批量上报（单次 1–100 条），支撑 PRD 第 13 节核心指标分析（如北极星指标 `trip_reopen`、转化漏斗、语音占比）。

| 字段名 | 类型 | 约束 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `bigint` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` | — | 自增主键 |
| `user_id` | `uuid` | `NULL, FK → users(id) ON DELETE SET NULL` | `NULL` | 用户 ID（账号注销后置空匿名化） |
| `name` | `text` | `NOT NULL, CHECK (char_length(name) <= 100)` | — | 事件名（如 `plan_generate_done`、`trip_reopen`） |
| `props` | `jsonb` | `NOT NULL` | `'{}'::jsonb` | 事件附加属性（严禁包含用户原话与令牌） |
| `created_at` | `timestamptz` | `NOT NULL` | `now()` | 服务端入库时间 |

- **索引**：
  - `events_name_created_idx ON events(name, created_at DESC)`（按事件名统计日活/转化趋势）
  - `events_user_created_idx ON events(user_id, created_at DESC) WHERE user_id IS NOT NULL`（按用户回溯留存与复访行为）

---

## 4. JSONB 字段契约规范

为防止 JSONB 沦为无约束垃圾桶，所有 JSONB 列均在后端 Pydantic v2 模型中强校验后再落库：

### 4.1 `trip_nodes.alternatives`（备选方案数组）
严格对齐 `contracts/openapi.json` 的 `NodeAlternative[]`：
```json
[
  {
    "title": "星野 Banta Cafe 海景咖啡馆",
    "category": "food",
    "description": "悬崖海景露台，适合下午吹风看日落",
    "duration_min": 60,
    "cost": 120
  }
]
```

### 4.2 `trip_edit_snapshots.snapshot_payload`（撤销快照）
记录 AI 局部改写前目标日程的完整元数据与节点列表，保证 `POST /v1/trips/{id}/undo` 可原子还原：
```json
{
  "day": {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "day_num": 2,
    "title": "海岸线漫游与咖啡时光",
    "pace_note": "10:00 后出发，轻松慢游",
    "distance_note": "约 18 km"
  },
  "nodes": [
    {
      "id": "7a9c...",
      "position": 0,
      "start_time": "10:30:00",
      "category": "sight",
      "title": "万座毛",
      "description": "标志性象鼻海崖",
      "duration_min": 60,
      "cost": 20,
      "transit_to_next": "驾车 18 分钟",
      "note": null,
      "poi_id": null,
      "lat": 26.5049,
      "lng": 127.8502,
      "verified": false,
      "user_modified": false,
      "alternatives": []
    }
  ]
}
```

### 4.3 `poi_cache.payload`（高德 POI 缓存体）
支持**负缓存**（`found: false`），避免对不存在的地点反复穿透请求高德 API：
```json
{
  "found": true,
  "poi_id": "B000A83C61",
  "name": "洱海生态廊道",
  "address": "云南省大理白族自治州大理市",
  "lat": 25.702412,
  "lng": 100.184621,
  "city_code": "0872",
  "adcode": "532901"
}
```

---

## 5. 完整可执行 PostgreSQL 16 DDL

以下脚本可直接作为 Alembic 初始迁移（`0001_initial_schema.py`）的 SQL 蓝本：

```sql
-- ============================================================================
-- QingTu (晴途) PostgreSQL 16 Initial Schema
-- Version: 1.1 | Tables: 12 | Encoding: UTF-8 | Timezone: UTC
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 通用 updated_at 自动更新触发器函数
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ----------------------------------------------------------------------------
-- Domain A: Auth (users, refresh_tokens)
-- ----------------------------------------------------------------------------

CREATE TABLE users (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  device_id        text NOT NULL UNIQUE CHECK (char_length(device_id) BETWEEN 8 AND 128),
  phone            text,
  consent_version  text,
  consented_at     timestamptz,
  created_at       timestamptz NOT NULL DEFAULT now(),
  deleted_at       timestamptz
);

COMMENT ON TABLE  users                 IS '用户表（MVP 匿名设备账号，预留 v1.1 手机号绑定）';
COMMENT ON COLUMN users.id              IS '用户全局唯一 ID';
COMMENT ON COLUMN users.device_id       IS '客户端设备唯一标识（长度 8-128）';
COMMENT ON COLUMN users.phone           IS 'v1.1 预留手机号（E.164 格式，非空唯一）';
COMMENT ON COLUMN users.consent_version IS '用户同意的隐私政策与用户协议版本号（国内合规留痕）';
COMMENT ON COLUMN users.consented_at    IS '用户同意隐私政策的时间（UTC）';
COMMENT ON COLUMN users.created_at      IS '账号注册时间（UTC）';
COMMENT ON COLUMN users.deleted_at      IS '软注销时间标记（NULL 表示活跃）';

CREATE UNIQUE INDEX users_phone_uk
  ON users (phone)
  WHERE phone IS NOT NULL;

CREATE TABLE refresh_tokens (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash   text NOT NULL UNIQUE,
  replaced_by  uuid REFERENCES refresh_tokens(id) ON DELETE SET NULL,
  expires_at   timestamptz NOT NULL,
  revoked_at   timestamptz,
  created_at   timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE  refresh_tokens             IS '刷新令牌表（30 天轮换，仅存哈希）';
COMMENT ON COLUMN refresh_tokens.id          IS '令牌记录唯一 ID';
COMMENT ON COLUMN refresh_tokens.user_id     IS '所属用户 ID';
COMMENT ON COLUMN refresh_tokens.token_hash  IS 'Refresh Token 的 SHA-256 哈希值（不存明文）';
COMMENT ON COLUMN refresh_tokens.replaced_by IS '轮换后签发的新令牌 ID（用于重放攻击检测）';
COMMENT ON COLUMN refresh_tokens.expires_at  IS '令牌过期时间（签发后 30 天）';
COMMENT ON COLUMN refresh_tokens.revoked_at  IS '令牌吊销时间（轮换或注销时写入）';
COMMENT ON COLUMN refresh_tokens.created_at  IS '令牌签发时间（UTC）';

CREATE INDEX refresh_tokens_user_active_idx
  ON refresh_tokens (user_id, expires_at)
  WHERE revoked_at IS NULL;

-- ----------------------------------------------------------------------------
-- Domain B: Trips (trips, trip_days, trip_nodes, trip_edit_snapshots)
-- ----------------------------------------------------------------------------

CREATE TABLE trips (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  destination   text NOT NULL,
  city_code     text,
  is_domestic   boolean NOT NULL DEFAULT true,
  start_date    date,
  days_count    smallint NOT NULL CHECK (days_count BETWEEN 1 AND 10),
  companions    text NOT NULL,
  rhythm        text NOT NULL,
  budget        integer NOT NULL CHECK (budget >= 0),
  total_cost    integer NOT NULL DEFAULT 0 CHECK (total_cost >= 0),
  styles        text[] NOT NULL DEFAULT '{}',
  constraints   text[] NOT NULL DEFAULT '{}',
  tagline       text,
  input_source  text NOT NULL CHECK (input_source IN ('voice', 'text')),
  raw_input     text CHECK (raw_input IS NULL OR char_length(raw_input) <= 1000),
  status        text NOT NULL DEFAULT 'generating'
                CHECK (status IN ('generating', 'ready', 'failed')),
  version       integer NOT NULL DEFAULT 1 CHECK (version >= 1),
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  deleted_at    timestamptz
);

COMMENT ON TABLE  trips              IS '行程主表（含需求参数、预估总花费、乐观锁版本与软删除）';
COMMENT ON COLUMN trips.id           IS '行程唯一 ID';
COMMENT ON COLUMN trips.user_id      IS '归属用户 ID';
COMMENT ON COLUMN trips.destination  IS '目的地名称（如：日本 · 冲绳）';
COMMENT ON COLUMN trips.city_code    IS '高德地理编码规整后的城市代码（海外可空）';
COMMENT ON COLUMN trips.is_domestic  IS '是否国内目的地（决定是否走高德 POI 校验）';
COMMENT ON COLUMN trips.start_date   IS '计划出发日期（未指定时可为空）';
COMMENT ON COLUMN trips.days_count   IS '行程天数（1-10 天）';
COMMENT ON COLUMN trips.companions   IS '同行人画像（如：情侣双人、独自出行）';
COMMENT ON COLUMN trips.rhythm       IS '行程节奏（如：松弛慢游、充实打卡）';
COMMENT ON COLUMN trips.budget       IS '目标总预算（整数人民币元）';
COMMENT ON COLUMN trips.total_cost   IS '当前行程预估总花费（整数人民币元，节点变动同事务维护）';
COMMENT ON COLUMN trips.styles       IS '兴趣风格标签数组';
COMMENT ON COLUMN trips.constraints  IS '个性化硬约束数组（如：不想早起、少步行）';
COMMENT ON COLUMN trips.tagline      IS 'AI 生成的一句话行程亮点摘要';
COMMENT ON COLUMN trips.input_source IS '原始需求输入方式（voice 语音 / text 文字）';
COMMENT ON COLUMN trips.raw_input    IS '用户原始输入文本或 ASR 最终转写（<=1000 字）';
COMMENT ON COLUMN trips.status       IS '行程生成状态（generating / ready / failed）';
COMMENT ON COLUMN trips.version      IS '乐观锁版本号（配合 If-Match 防并发覆盖）';
COMMENT ON COLUMN trips.created_at   IS '创建时间（UTC）';
COMMENT ON COLUMN trips.updated_at   IS '最后更新时间（UTC，触发器自动维护）';
COMMENT ON COLUMN trips.deleted_at   IS '软删除时间（支持 30 天内撤销恢复）';

CREATE INDEX trips_user_created_idx
  ON trips (user_id, created_at DESC)
  WHERE deleted_at IS NULL;

CREATE INDEX trips_deleted_purge_idx
  ON trips (deleted_at)
  WHERE deleted_at IS NOT NULL;

CREATE TRIGGER trg_trips_updated_at
  BEFORE UPDATE ON trips
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE trip_days (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trip_id        uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  day_num        smallint NOT NULL CHECK (day_num BETWEEN 1 AND 10),
  title          text NOT NULL,
  area           text,
  pace_note      text,
  distance_note  text,
  status         text NOT NULL DEFAULT 'ready'
                 CHECK (status IN ('pending', 'generating', 'ready', 'failed')),
  error_code     text,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT trip_days_trip_day_uk UNIQUE (trip_id, day_num)
);

COMMENT ON TABLE  trip_days               IS '分天日程表（每份行程 1-10 天，支持单天状态与失败重试）';
COMMENT ON COLUMN trip_days.id            IS '日程唯一 ID';
COMMENT ON COLUMN trip_days.trip_id       IS '所属行程 ID';
COMMENT ON COLUMN trip_days.day_num       IS '第几天（从 1 开始，与 trip_id 联合唯一）';
COMMENT ON COLUMN trip_days.title         IS '当日主题标题';
COMMENT ON COLUMN trip_days.area          IS '大纲规划出的当日核心片区（用于重试与局部改写上下文）';
COMMENT ON COLUMN trip_days.pace_note     IS '当日节奏说明（如：10:30 出发，步行少）';
COMMENT ON COLUMN trip_days.distance_note IS '当日总里程与动线说明';
COMMENT ON COLUMN trip_days.status        IS '当天生成状态（pending / generating / ready / failed）';
COMMENT ON COLUMN trip_days.error_code    IS '单天生成失败时的统一错误码';
COMMENT ON COLUMN trip_days.created_at    IS '创建时间（UTC）';
COMMENT ON COLUMN trip_days.updated_at    IS '最后更新时间（UTC）';

CREATE TRIGGER trg_trip_days_updated_at
  BEFORE UPDATE ON trip_days
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE trip_nodes (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  day_id             uuid NOT NULL REFERENCES trip_days(id) ON DELETE CASCADE,
  position           integer NOT NULL CHECK (position >= 0),
  start_time         time NOT NULL,
  category           text NOT NULL CHECK (category IN ('sight', 'food', 'transit', 'stay')),
  title              text NOT NULL,
  area               text,
  description        text,
  duration_min       integer CHECK (duration_min IS NULL OR duration_min >= 0),
  cost               integer NOT NULL DEFAULT 0 CHECK (cost >= 0),
  transit_to_next    text,
  transit_estimated  boolean NOT NULL DEFAULT false,
  note               text,
  poi_id             text,
  lat                double precision CHECK (lat IS NULL OR lat BETWEEN -90 AND 90),
  lng                double precision CHECK (lng IS NULL OR lng BETWEEN -180 AND 180),
  verified           boolean NOT NULL DEFAULT false,
  user_modified      boolean NOT NULL DEFAULT false,
  alternatives       jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT trip_nodes_day_position_uk
    UNIQUE (day_id, position) DEFERRABLE INITIALLY DEFERRED
);

COMMENT ON TABLE  trip_nodes                   IS '行程节点表（时间轴活动、POI 坐标与备选方案）';
COMMENT ON COLUMN trip_nodes.id                IS '节点唯一 ID';
COMMENT ON COLUMN trip_nodes.day_id            IS '所属日程 ID';
COMMENT ON COLUMN trip_nodes.position          IS '当天内排序序号（可延迟唯一约束，支持单事务调序）';
COMMENT ON COLUMN trip_nodes.start_time        IS '计划开始时间（HH:MM）';
COMMENT ON COLUMN trip_nodes.category          IS '节点类别（sight 景点 / food 美食 / transit 交通 / stay 住宿）';
COMMENT ON COLUMN trip_nodes.title             IS '节点名称';
COMMENT ON COLUMN trip_nodes.area              IS '所在片区（对应 NodeDraft.area，用于 POI 校验与排序）';
COMMENT ON COLUMN trip_nodes.description       IS '亮点介绍与推荐理由';
COMMENT ON COLUMN trip_nodes.duration_min      IS '建议游玩或停留时长（分钟）';
COMMENT ON COLUMN trip_nodes.cost              IS '预估参考花费（整数人民币元）';
COMMENT ON COLUMN trip_nodes.transit_to_next   IS '前往下一节点的交通方式与耗时说明';
COMMENT ON COLUMN trip_nodes.transit_estimated IS '交通耗时是否为高德路径失败后的直线距离估算值';
COMMENT ON COLUMN trip_nodes.note              IS '用户自定义备注';
COMMENT ON COLUMN trip_nodes.poi_id            IS '高德标准 POI ID（未命中或海外为空）';
COMMENT ON COLUMN trip_nodes.lat               IS '地点纬度（-90 至 90）';
COMMENT ON COLUMN trip_nodes.lng               IS '地点经度（-180 至 180）';
COMMENT ON COLUMN trip_nodes.verified          IS '是否通过高德 POI 真实性校验';
COMMENT ON COLUMN trip_nodes.user_modified     IS '用户手动修改保护锁（AI 局部改写默认不覆盖）';
COMMENT ON COLUMN trip_nodes.alternatives      IS '1-3 个同区域备选方案（JSONB 数组）';
COMMENT ON COLUMN trip_nodes.created_at        IS '创建时间（UTC）';
COMMENT ON COLUMN trip_nodes.updated_at        IS '最后更新时间（UTC）';

CREATE TRIGGER trg_trip_nodes_updated_at
  BEFORE UPDATE ON trip_nodes
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE trip_edit_snapshots (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trip_id           uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  day_id            uuid NOT NULL REFERENCES trip_days(id) ON DELETE CASCADE,
  base_version      integer NOT NULL CHECK (base_version >= 1),
  applied_version   integer NOT NULL CHECK (applied_version > base_version),
  instruction       text NOT NULL CHECK (char_length(instruction) <= 500),
  snapshot_payload  jsonb NOT NULL,
  ops_payload       jsonb NOT NULL DEFAULT '[]'::jsonb,
  used_at           timestamptz,
  expires_at        timestamptz NOT NULL DEFAULT (now() + interval '24 hours'),
  created_at        timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE  trip_edit_snapshots                  IS 'AI 追问局部改写撤销快照表（持久化 undo_token）';
COMMENT ON COLUMN trip_edit_snapshots.id               IS '快照唯一 ID（作为 undo_token 返回给客户端）';
COMMENT ON COLUMN trip_edit_snapshots.trip_id          IS '所属行程 ID';
COMMENT ON COLUMN trip_edit_snapshots.day_id           IS '被改写的目标日程 ID';
COMMENT ON COLUMN trip_edit_snapshots.base_version     IS 'AI 改写前的行程版本号';
COMMENT ON COLUMN trip_edit_snapshots.applied_version  IS 'AI 改写生效后的行程版本号';
COMMENT ON COLUMN trip_edit_snapshots.instruction      IS '触发本次改写的用户追问指令（<=500 字）';
COMMENT ON COLUMN trip_edit_snapshots.snapshot_payload IS '改写前当天日程与全部节点的完整快照（JSONB）';
COMMENT ON COLUMN trip_edit_snapshots.ops_payload      IS '本次 AI 工具调用执行的增量操作 ops 列表（JSONB）';
COMMENT ON COLUMN trip_edit_snapshots.used_at          IS '撤销消费时间（非空表示已使用，防止重复撤销）';
COMMENT ON COLUMN trip_edit_snapshots.expires_at       IS '快照过期时间（默认 24 小时后清理）';
COMMENT ON COLUMN trip_edit_snapshots.created_at       IS '快照创建时间（UTC）';

CREATE INDEX trip_edit_snapshots_trip_idx
  ON trip_edit_snapshots (trip_id, created_at DESC);

CREATE INDEX trip_edit_snapshots_expires_idx
  ON trip_edit_snapshots (expires_at);

-- ----------------------------------------------------------------------------
-- Domain C: AI & Maps (generation_jobs, generation_job_events, ai_calls, poi_cache)
-- ----------------------------------------------------------------------------

CREATE TABLE generation_jobs (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trip_id          uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  user_id          uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status           text NOT NULL DEFAULT 'running'
                   CHECK (status IN ('running', 'succeeded', 'failed', 'canceled')),
  stage            text
                   CHECK (stage IS NULL OR stage IN ('outline', 'days', 'verify', 'transit', 'budget')),
  error_code       text,
  idempotency_key  text NOT NULL CHECK (char_length(idempotency_key) BETWEEN 8 AND 128),
  prompt_version   text,
  started_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now(),
  finished_at      timestamptz,
  CONSTRAINT generation_jobs_user_idem_uk UNIQUE (user_id, idempotency_key)
);

COMMENT ON TABLE  generation_jobs                 IS '异步行程生成任务表（幂等防重与 SSE 断线补偿）';
COMMENT ON COLUMN generation_jobs.id              IS '生成任务唯一 ID（job_id）';
COMMENT ON COLUMN generation_jobs.trip_id         IS '关联的行程 ID';
COMMENT ON COLUMN generation_jobs.user_id         IS '发起生成的用户 ID';
COMMENT ON COLUMN generation_jobs.status          IS '任务状态（running / succeeded / failed / canceled）';
COMMENT ON COLUMN generation_jobs.stage           IS '当前流水线阶段（outline / days / verify / transit / budget）';
COMMENT ON COLUMN generation_jobs.error_code      IS '任务失败时的统一错误码';
COMMENT ON COLUMN generation_jobs.idempotency_key IS '客户端幂等键（Idempotency-Key，与 user_id 联合唯一）';
COMMENT ON COLUMN generation_jobs.prompt_version  IS '本次生成使用的主提示词版本号（如 gen_day@v1）';
COMMENT ON COLUMN generation_jobs.started_at      IS '任务开始时间（UTC）';
COMMENT ON COLUMN generation_jobs.updated_at      IS '最近阶段心跳更新时间（用于识别僵死任务）';
COMMENT ON COLUMN generation_jobs.finished_at     IS '任务结束时间（成功/失败/取消时写入）';

CREATE INDEX generation_jobs_trip_idx
  ON generation_jobs (trip_id);

CREATE INDEX generation_jobs_running_idx
  ON generation_jobs (status, updated_at)
  WHERE status = 'running';

CREATE TRIGGER trg_generation_jobs_updated_at
  BEFORE UPDATE ON generation_jobs
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE generation_job_events (
  id          bigint PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
  job_id      uuid NOT NULL REFERENCES generation_jobs(id) ON DELETE CASCADE,
  event_type  text NOT NULL CHECK (event_type IN ('stage', 'day_ready', 'done', 'error')),
  payload     jsonb NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE  generation_job_events            IS '生成任务 SSE 事件流表（支撑跨 Worker 推送与 Last-Event-ID 断线回放）';
COMMENT ON COLUMN generation_job_events.id         IS '全局单调递增事件 ID（直接作为 SSE id 与 Last-Event-ID）';
COMMENT ON COLUMN generation_job_events.job_id     IS '所属生成任务 ID';
COMMENT ON COLUMN generation_job_events.event_type IS 'SSE 事件类型（stage / day_ready / done / error）';
COMMENT ON COLUMN generation_job_events.payload    IS 'SSE 事件 JSONB 载荷（严格匹配 realtime-events.schema.json）';
COMMENT ON COLUMN generation_job_events.created_at IS '事件产生时间（UTC）';

CREATE INDEX generation_job_events_job_id_idx
  ON generation_job_events (job_id, id);

CREATE TABLE ai_calls (
  id              bigint PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
  user_id         uuid REFERENCES users(id) ON DELETE SET NULL,
  trip_id         uuid REFERENCES trips(id) ON DELETE SET NULL,
  job_id          uuid REFERENCES generation_jobs(id) ON DELETE SET NULL,
  kind            text NOT NULL CHECK (kind IN ('intent', 'outline', 'day', 'edit')),
  provider        text NOT NULL,
  model           text NOT NULL,
  prompt_version  text,
  input_tokens    integer CHECK (input_tokens IS NULL OR input_tokens >= 0),
  output_tokens   integer CHECK (output_tokens IS NULL OR output_tokens >= 0),
  latency_ms      integer CHECK (latency_ms IS NULL OR latency_ms >= 0),
  retries         smallint NOT NULL DEFAULT 0 CHECK (retries >= 0),
  ok              boolean NOT NULL,
  error_code      text,
  created_at      timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE  ai_calls                IS '大模型调用明细表（仅存脱敏成本与性能指标，不存原话）';
COMMENT ON COLUMN ai_calls.id             IS '自增流水主键';
COMMENT ON COLUMN ai_calls.user_id        IS '归属用户 ID（用户注销后置空匿名化）';
COMMENT ON COLUMN ai_calls.trip_id        IS '关联行程 ID（覆盖追问改写，支持按行程汇总全周期成本）';
COMMENT ON COLUMN ai_calls.job_id         IS '关联生成任务 ID（意图解析或局部改写时可为空）';
COMMENT ON COLUMN ai_calls.kind           IS '调用场景类别（intent 意图 / outline 大纲 / day 分天 / edit 改写）';
COMMENT ON COLUMN ai_calls.provider       IS '模型服务商标识（如 qwen / deepseek / fake）';
COMMENT ON COLUMN ai_calls.model          IS '具体调用的模型名称';
COMMENT ON COLUMN ai_calls.prompt_version IS '提示词模板版本号';
COMMENT ON COLUMN ai_calls.input_tokens   IS '本次请求输入 Token 数';
COMMENT ON COLUMN ai_calls.output_tokens  IS '本次响应输出 Token 数';
COMMENT ON COLUMN ai_calls.latency_ms     IS '单次模型调用耗时（毫秒）';
COMMENT ON COLUMN ai_calls.retries        IS '重试次数（含 Schema 校验失败纠错与网络重试）';
COMMENT ON COLUMN ai_calls.ok             IS '本次调用是否成功';
COMMENT ON COLUMN ai_calls.error_code     IS '调用失败时的错误码';
COMMENT ON COLUMN ai_calls.created_at     IS '调用发生时间（UTC）';

CREATE INDEX ai_calls_created_idx
  ON ai_calls (created_at DESC);

CREATE INDEX ai_calls_job_idx
  ON ai_calls (job_id)
  WHERE job_id IS NOT NULL;

CREATE INDEX ai_calls_trip_idx
  ON ai_calls (trip_id)
  WHERE trip_id IS NOT NULL;

CREATE INDEX ai_calls_kind_model_idx
  ON ai_calls (kind, model, created_at DESC);

CREATE TABLE poi_cache (
  city        text NOT NULL,
  query       text NOT NULL,
  payload     jsonb NOT NULL,
  expires_at  timestamptz NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (city, query)
);

COMMENT ON TABLE  poi_cache            IS '高德 POI 检索缓存表（TTL 30 天，支持负缓存）';
COMMENT ON COLUMN poi_cache.city       IS '规整后的城市名或高德 city_code（联合主键）';
COMMENT ON COLUMN poi_cache.query      IS '归一化地点检索词（联合主键）';
COMMENT ON COLUMN poi_cache.payload    IS '缓存的高德标准 POI 结果 JSONB（含 found 标记、坐标与地址）';
COMMENT ON COLUMN poi_cache.expires_at IS '缓存过期时间（写入后 30 天）';
COMMENT ON COLUMN poi_cache.created_at IS '缓存写入或刷新时间（UTC）';

CREATE INDEX poi_cache_expires_idx
  ON poi_cache (expires_at);

-- ----------------------------------------------------------------------------
-- Domain D: Quota & Analytics (usage_counters, events)
-- ----------------------------------------------------------------------------

CREATE TABLE usage_counters (
  user_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  day         date NOT NULL,
  kind        text NOT NULL CHECK (kind IN ('generate', 'ai_edit', 'intent', 'asr')),
  count       integer NOT NULL DEFAULT 0 CHECK (count >= 0),
  updated_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, day, kind)
);

COMMENT ON TABLE  usage_counters            IS '用户日限额原子计数表（纯 PG Upsert 防超限）';
COMMENT ON COLUMN usage_counters.user_id    IS '用户 ID（联合主键）';
COMMENT ON COLUMN usage_counters.day        IS '业务自然日（按 Asia/Shanghai 统计，联合主键）';
COMMENT ON COLUMN usage_counters.kind       IS '限额动作类别（generate / ai_edit / intent / asr，联合主键）';
COMMENT ON COLUMN usage_counters.count      IS '当日已消耗次数';
COMMENT ON COLUMN usage_counters.updated_at IS '最近一次递增时间（UTC）';

CREATE INDEX usage_counters_day_idx
  ON usage_counters (day);

CREATE TRIGGER trg_usage_counters_updated_at
  BEFORE UPDATE ON usage_counters
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE events (
  id          bigint PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
  user_id     uuid REFERENCES users(id) ON DELETE SET NULL,
  name        text NOT NULL CHECK (char_length(name) <= 100),
  props       jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at  timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE  events            IS '产品行为埋点事件表（支持批量上报与留存分析）';
COMMENT ON COLUMN events.id         IS '自增流水主键';
COMMENT ON COLUMN events.user_id    IS '用户 ID（账号注销后置空匿名化）';
COMMENT ON COLUMN events.name       IS '埋点事件名称（<=100 字，如 trip_reopen）';
COMMENT ON COLUMN events.props      IS '事件附加属性 JSONB（严禁含用户原话与令牌）';
COMMENT ON COLUMN events.created_at IS '服务端入库时间（UTC）';

CREATE INDEX events_name_created_idx
  ON events (name, created_at DESC);

CREATE INDEX events_user_created_idx
  ON events (user_id, created_at DESC)
  WHERE user_id IS NOT NULL;
```

---

## 6. 核心事务与并发模式（SQL 范式）

### 6.1 乐观锁版本更新（`If-Match`）
所有修改行程/节点的写接口（`PATCH/DELETE node`、`POST node`、`reorder`、`shuffle`、`ai-edit`、`undo`）必须在事务开头先锁定并校验版本：
```sql
UPDATE trips
SET version = version + 1, updated_at = now()
WHERE id = :trip_id
  AND user_id = :user_id
  AND deleted_at IS NULL
  AND version = :expected_version
RETURNING version;
-- 若返回 0 行：判断行程是否存在；存在则抛 409 VERSION_CONFLICT，不存在抛 404 NOT_FOUND
```

### 6.2 单事务无冲突节点重排（`POST /v1/trips/{id}/days/{n}/reorder`）
利用 `trip_nodes_day_position_uk DEFERRABLE INITIALLY DEFERRED`，事务提交时才检查唯一性，避免交换 `position` 报中间态冲突：
```sql
BEGIN;
-- 1. 乐观锁校验并递增 trips.version
-- 2. 校验传入 node_ids 与该 day_id 现有节点集合完全一致
-- 3. 批量更新 position（使用 unnest 一次 SQL 完成）
UPDATE trip_nodes AS n
SET position = v.new_pos
FROM unnest(:node_ids::uuid[]) WITH ORDINALITY AS v(node_id, new_pos)
WHERE n.id = v.node_id AND n.day_id = :day_id;
COMMIT;
```

### 6.3 无锁原子日限额控制（`usage_counters`）
高并发下无需分布式锁，单条 PostgreSQL Upsert 即可保证严格不超额：
```sql
INSERT INTO usage_counters (user_id, day, kind, count)
VALUES (:user_id, (now() AT TIME ZONE 'Asia/Shanghai')::date, :kind, 1)
ON CONFLICT (user_id, day, kind)
DO UPDATE SET count = usage_counters.count + 1
WHERE usage_counters.count < :daily_limit
RETURNING count;
-- 若返回 0 行（条件未满足），说明已达到每日上限，立即抛 429 QUOTA_EXCEEDED
```
> 注意：相比先 `+1` 再判断超限，把 `WHERE usage_counters.count < :daily_limit` 放进 `DO UPDATE` 子句可以避免超限请求继续把 `count` 越加越大，语义更干净！

### 6.4 生成任务幂等防重（`POST /v1/trips/generate`）
```sql
-- 先查同 (user_id, idempotency_key) 是否已存在任务；
-- 若并发撞车触发 UniqueViolation，捕获后回查返回已有 (job_id, trip_id)。
SELECT id AS job_id, trip_id
FROM generation_jobs
WHERE user_id = :user_id AND idempotency_key = :idem_key;
```

### 6.5 AI 追问改写与撤销（`ai-edit` & `undo`）
- **改写事务**：校验 `If-Match` → 读取当天完整快照写入 `trip_edit_snapshots` → 应用 `ops[]` 更新 `trip_nodes` → 同步重算 `trips.total_cost` 并递增 `trips.version` → 提交并返回 `undo_token = snapshot.id`。
- **撤销事务**：校验 `If-Match` → 锁定 `trip_edit_snapshots`（要求 `id = :undo_token AND trip_id = :trip_id AND used_at IS NULL AND expires_at > now()`）→ 仅允许当 `trips.version == applied_version` 时回滚（若期间用户又做了新编辑则返回 `409 VERSION_CONFLICT`）→ 删除当天当前节点并按 `snapshot_payload` 完整还原 → 标记 `used_at = now()` → 同步重算 `trips.total_cost` 并递增 `trips.version` → 提交。

### 6.6 跨 Worker SSE 事件回放与 ASR 并发控制（无 Redis 方案）
- **SSE `Last-Event-ID` 断点续传**：生成流水线每推进一个阶段或完成一天，向 `generation_job_events` 写入一条事件并执行 `SELECT pg_notify('job_events_' || :job_id, :event_id)`；任意 Worker 接到 `GET /v1/jobs/{id}/events` 后先查询 `WHERE job_id = :job_id AND id > :last_event_id ORDER BY id ASC` 回放历史事件，再监听新事件，彻底解除多 Worker 内存隔离问题。
- **ASR 单用户并发 1 连接控制**：`WSS /v1/asr/stream` 建立连接时，在独立连接上申请 PostgreSQL 会话级顾问锁 `SELECT pg_try_advisory_lock(hashtext('asr:' || :user_id::text))`；返回 `false` 立即拒绝并发连接，连接正常关闭或进程异常崩溃时锁自动释放，无需维护易泄漏的锁表。
- **刻意不建表的边界说明**：`POST /v1/intent/parse` 在契约中采用前端上送 `messages[]` 的无状态解析设计，MVP 阶段不建 `chat_sessions` 表，减少存储与隐私留存面。

---

## 7. API 端点与数据表读写映射矩阵

| API 端点 | 读表 | 写表 | 并发/事务关键约束 |
| :--- | :--- | :--- | :--- |
| `POST /v1/auth/device` | `users` | `users`, `refresh_tokens` | `device_id` Upsert，签发新令牌哈希 |
| `POST /v1/auth/refresh` | `refresh_tokens`, `users` | `refresh_tokens` | 单事务轮换：吊销旧令牌并写 `replaced_by` |
| `POST /v1/intent/parse` | — | `usage_counters`, `ai_calls` | 原子扣减 `intent` 限额（100/日） |
| `WSS /v1/asr/stream` | — | `usage_counters` | 建连时扣减 `asr` 限额（30/日），**音频零入库** |
| `POST /v1/trips/generate` | `generation_jobs` | `usage_counters`, `trips`, `generation_jobs` | `Idempotency-Key` 幂等 + `generate` 限额（5/日） |
| `GET /v1/jobs/{id}` / `SSE` | `generation_jobs`, `generation_job_events`, `trip_days` | — | 跨 Worker 按 `Last-Event-ID` 顺序回放事件并查询已完成天 |
| `POST /v1/jobs/{id}/cancel` | `generation_jobs` | `generation_jobs`, `trips` | 仅 `running` 状态可置为 `canceled` |
| `GET /v1/trips` | `trips` | — | 走部分索引 `trips_user_created_idx` |
| `GET /v1/trips/{id}` | `trips`, `trip_days`, `trip_nodes` | — | `selectinload` 避免 N+1 查询 |
| `DELETE /v1/trips/{id}` | `trips` | `trips` | 写 `deleted_at = now()` 软删除 |
| `POST /v1/trips/{id}/restore` | `trips` | `trips` | 置 `deleted_at = NULL` 撤销删除 |
| `PATCH/DELETE/POST node` | `trips`, `trip_days`, `trip_nodes` | `trips`, `trip_nodes` | `If-Match` 乐观锁 + 每天至少 1 节点校验 |
| `POST /days/{n}/reorder` | `trips`, `trip_days`, `trip_nodes` | `trips`, `trip_nodes` | `If-Match` + 可延迟唯一约束单事务重排 |
| `POST /days/{n}/shuffle` | `trips`, `trip_days`, `trip_nodes` | `trips`, `trip_nodes` | `If-Match` + 用 `alternatives` 替换未锁定节点 |
| `POST /v1/trips/{id}/ai-edit` | `trips`, `trip_days`, `trip_nodes`, `poi_cache` | `usage_counters`, `trip_edit_snapshots`, `trip_nodes`, `trips`, `ai_calls`, `poi_cache` | `If-Match` + `ai_edit` 限额（30/日）+ 写撤销快照 |
| `POST /v1/trips/{id}/undo` | `trips`, `trip_edit_snapshots` | `trips`, `trip_days`, `trip_nodes`, `trip_edit_snapshots` | `If-Match` + 校验 `used_at IS NULL` 与版本连续 |
| `POST /v1/events` | — | `events` | 单条批量 `INSERT`（1–100 条） |
| `DELETE /v1/me` | `users` | 全域级联删除/匿名化 | 见第 8 节隐私与级联矩阵 |

---

## 8. 隐私合规、级联删除与数据运维策略

### 8.1 `DELETE /v1/me` 账号注销清数矩阵

| 数据表 | 外键策略 | 执行结果 | 合规依据 |
| :--- | :--- | :--- | :--- |
| `users` | 主表删除 | 物理删除用户主记录 | 《个人信息保护法》删除权 |
| `refresh_tokens` | `ON DELETE CASCADE` | 全部令牌哈希立即物理清除 | 立即失效所有终端会话 |
| `trips` → `trip_days` → `trip_nodes` | `ON DELETE CASCADE` | 所有行程、日程、节点及 `raw_input` 彻底物理清除 | 清除个人出行记录与原话 |
| `trip_edit_snapshots` | `ON DELETE CASCADE` | 所有改写快照与追问指令彻底清除 | 清除用户指令历史 |
| `generation_jobs` → `generation_job_events` | `ON DELETE CASCADE` | 所有生成任务与 SSE 事件流记录彻底清除 | 清除任务与过程记录 |
| `usage_counters` | `ON DELETE CASCADE` | 所有限额计数记录彻底清除 | 清除个人使用记录 |
| `ai_calls` | `ON DELETE SET NULL` | `user_id`、`job_id` 置空，保留匿名 Token/延迟统计 | 仅保留无个人身份关联的财务/性能统计 |
| `events` | `ON DELETE SET NULL` | `user_id` 置空，保留匿名产品聚合统计 | 符合去标识化统计要求 |

### 8.2 定时清理任务与保留策略（Cron / 后台定时作业）

| 清理对象 | 保留周期 | 执行策略 |
| :--- | :--- | :--- |
| `trips`（已软删除） | 30 天 | 每日低峰期 `DELETE FROM trips WHERE deleted_at < now() - interval '30 days'` |
| `trip_edit_snapshots` | 24 小时 | 每日清理 `WHERE expires_at < now()` |
| `generation_job_events` | 7 天 | 每日清理 `WHERE created_at < now() - interval '7 days'`（已完成任务的事件流） |
| `refresh_tokens` | 过期后 7 天 | 每日清理 `WHERE expires_at < now() - interval '7 days'` |
| `poi_cache` | 30 天 | 每日清理 `WHERE expires_at < now()` |
| `usage_counters` | 90 天 | 每月清理 `WHERE day < current_date - 90` |
| 托管 PG 自动备份 | 7 天 | 托管实例每日全量自动备份 + PITR（时间点恢复），MVP 上线前执行一次恢复演练 |

### 8.3 SQLAlchemy 2.0 异步工程注意事项
1. **并发会话隔离**：并行生成每天行程时（`asyncio.Semaphore(5)`），**严禁**在多个并发协程间共享同一个 `AsyncSession`。推荐做法：先并发完成所有天的 LLM + 高德 HTTP 调用，再在单次短事务中统一持久化；或为每个协程通过 `async_sessionmaker` 分配独立短会话。
2. **避免 N+1 查询**：查询 `TripDetail` 时使用 `selectinload(Trip.days).selectinload(TripDay.nodes)`，并在 ORM 关系上声明 `order_by`（`TripDay.day_num`、`TripNode.position`）。
3. **连接池配置**：MVP 2 Workers 环境下，单 Worker `pool_size=5, max_overflow=10`，总连接上限 ≤ 30，安全适配入门级托管 PG 连接数限制。

---

## 9. 后续演进预留（v1.1 → Scale-Out）

1. **v1.1 手机号 / 微信绑定**：直接启用 `users.phone`，按需新增 `user_identities(provider, provider_uid, user_id)` 支持微信 UnionID 绑定，匿名期间产生的 `trips` 自动归属原 `user_id`，零数据迁移成本。
2. **v1.1 行程分享**：新增 `trip_shares(token, trip_id, expires_at, revoked_at)`，只读快照或实时读取 `trips`。
3. **流量增长扩容**：将 `poi_cache`、`usage_counters` 与 SSE 广播迁移至 Redis，PostgreSQL 专注核心事务表；`events` 与 `ai_calls` 按月启用 PostgreSQL 原生声明式分区（`PARTITION BY RANGE (created_at)`）。
