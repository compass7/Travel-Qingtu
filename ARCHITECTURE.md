# 晴途 QingTu · 技术底座与系统架构设计文档

> **文档性质**：基于本项目现有核心文档综合提炼的系统级技术底座与架构全景说明书  
> **参考真相源**：[PRD.md](./PRD.md) · [TECH_SPEC.md](./TECH_SPEC.md) · [CONSTRAINTS_REGISTRY.md](./CONSTRAINTS_REGISTRY.md) · [AGENTS.md](./AGENTS.md) · [app/AGENTS.md](./app/AGENTS.md) · [server/AGENTS.md](./server/AGENTS.md) · [contracts/README.md](./contracts/README.md)  
> **适用阶段**：MVP（8 周内测版）及向 V1.x 水平扩展演进

---

## 1. 产品目标与架构总纲

### 1.1 业务目标到技术指标的映射

晴途（QingTu）定位于一款**只专注“定制分天旅行计划”**的 AI 移动应用：用户通过语音或文字说出一句话，系统在 30 秒内生成一份**地理顺路、地点真实可校验、带预算分配且支持节点级微调**的结构化行程。

核心业务诉求直接决定了技术底座的关键 SLA 与非功能指标：

| 维度 | 核心指标 / 约束 | 对应技术底座支撑机制 |
| :--- | :--- | :--- |
| **生成时延** | 首版行程生成 `P90 ≤ 30s`；AI 追问局部改写 `P90 ≤ 5s` | 大纲 + 分天并发生成（`Semaphore(5)`）+ SSE 分阶段流式推送 `day_ready` + 局部改写仅传当天上下文 |
| **语音体验** | 流式 ASR 首字延迟 `≤ 1s`；单次录音上限 `60s` | Flutter `record` PCM 16kHz/16bit/mono 流式采集 + WSS 100ms 二进制帧代理 + 1.2s/8 字节流实时标签解析 |
| **地点真实性** | 无效/不存在地点占比 `≤ 2%`；国内 POI 命中率 `≥ 90%` | 服务端集成高德 Web 服务 API 校验 + 备选替换 + 30 天 `poi_cache` + 海外/降级标注 `verified=false` |
| **结构化可靠性** | LLM Schema 一次通过率 `≥ 90%`，重试后 `≥ 99%` | Pydantic v2 强校验 + 错误信息回灌重试（最多 2 次）+ 主备模型切换（通义千问 → DeepSeek） |
| **交互与可用性** | 页面流畅度 `≥ 55fps`；核心服务可用性 `≥ 99.5%` | Flutter 自绘动效与 `CustomPainter` 路线图 + 节点微调乐观更新/回滚 + 外部依赖优雅降级 |
| **安全与合规** | 零客户端密钥、零音频落盘、日志全脱敏、支持注销 | 全链路 HTTPS/WSS + 服务端集中代理第三方 API + 内存流式转发 ASR + `DELETE /v1/me` 彻底清数 |

### 1.2 六大核心架构原则

1. **密钥零下发与 Provider 抽象隔离**：所有大模型、ASR、高德地图密钥仅存于服务端环境，客户端绝不持有。后端通过 `providers/{llm,asr,maps}/base.py` 屏蔽厂商差异，且每个 Provider 必须配套确定性 `fake.py` 实现，支持零外网离线开发与高可靠 CI 集成测试。
2. **契约优先（Contract-First）与单真相源**：`contracts/openapi.json`（OpenAPI 3.1）与 `contracts/realtime-events.schema.json`（JSON Schema Draft 2020-12）是前后端唯一通信真相源。后端变更 Schema 后通过脚本确定性导出，前端通过 `swagger_parser` + `build_runner` 自动生成类型安全的 Dio 与 Freezed 代码，严禁手改生成产物。
3. **MVP 极简底座（PG-Only）与无状态扩容预留**：MVP 阶段**不引入 Redis 与独立消息队列**，由 PostgreSQL 16 一体化承载关系表、JSONB、POI 缓存、原子日限额计数及生成任务状态；服务进程保持无状态化（关键状态落库），以便后续平滑演进至“多实例 + Redis Pub/Sub + Arq/Celery Worker”。
4. **分层架构机械化硬门禁**：不仅依靠文档约定，更通过编译/静态分析工具强制执行架构边界——后端由 `import-linter`、`mypy --strict`、`ruff (ASYNC/FAST/S)` 守门，前端由 `very_good_analysis`、`riverpod_lint`、`custom_lint` 守门。
5. **并发安全与幂等性内建**：行程生成强制携带 `Idempotency-Key` 防止弱网重复触发；所有行程/节点变更强制携带 `If-Match`（或 `base_version`）执行乐观锁校验，冲突返回 `409 VERSION_CONFLICT`；同天节点重排在单事务下利用可延迟唯一约束完成。
6. **多 Agent 协作治理底座**：Monorepo 按 `app/`、`server/`、`contracts/` 严格划分写入所有权，配套目录级 `AGENTS.md` 规则与 `.agents/skills/` 标准化工作流，避免前后端并行开发产生架构漂移。

### 1.3 架构演进取舍（PRD 草案 vs 锁定 MVP 技术底座）

项目从 [PRD.md](./PRD.md) 初始草案收敛至 [TECH_SPEC.md](./TECH_SPEC.md) 与 [CONSTRAINTS_REGISTRY.md](./CONSTRAINTS_REGISTRY.md) 锁定方案，核心取舍如下：

| 架构领域 | PRD 初期设想 | MVP 锁定技术底座 | 核心原因与演进路径 |
| :--- | :--- | :--- | :--- |
| **移动端框架** | React Native (Expo) 备选 Flutter | **Flutter 3.x + Dart 3**（Riverpod + go_router） | 一套代码覆盖 iOS/Android，自绘能力强，天然契合 13 柱声波与路线图 |
| **缓存与限流** | PostgreSQL + Redis | **纯 PostgreSQL 16** + `slowapi` 内存 IP 限流 | 减少 MVP 运维组件；流量增长后引入 Redis 承接 SSE 广播与分布式限流 |
| **账号体系** | 手机号 / 微信一键登录 | **匿名设备登录（JWT）**，表结构预留 `phone` | 避开短信签名/微信资质审核长周期阻塞 MVP，v1.1 支持匿名账号无缝绑定 |
| **路线可视化** | 真实地图 SDK + 经纬度 | **`CustomPainter` 自绘路线示意图**（归一化坐标） | 显著降低包体积、SDK 隐私合规成本与首版工期；真实底图与导航规划至 v1.1 |
| **数据建模** | 行程整体存 JSONB | **关系表（`trips/days/nodes`）+ 局部 JSONB** | 关系表便于单节点原子增删改、重排与统计；`alternatives` 与缓存使用 JSONB |

---

## 2. 总体系统架构

晴途采用经典的前后端分离 + 服务端 AI 编排网关架构，共划分为 **7 个逻辑层次**：

```mermaid
flowchart TB
    subgraph L1["1. 移动端接入层 · Flutter 3.x (app/)"]
        direction LR
        UI["8 个核心页面<br/>01 欢迎 / 02 首页 / 03 对话 / 04 语音<br/>05 确认 / 06 规划 / 07 详情 / 08 总览"]
        STATE["Riverpod 状态层<br/>@riverpod codegen · 乐观更新"]
        NET["网络与采集层<br/>Dio(Gen API) · SseClient · AsrWsClient<br/>record(PCM 16k) · CustomPainter"]
        UI --> STATE --> NET
    end

    subgraph L2["2. 边缘网关与契约层 (Edge & Contracts)"]
        direction LR
        GW["Caddy / Nginx<br/>HTTPS / WSS 终结 · 反向代理"]
        CONTRACT["契约单真相源<br/>openapi.json (3.1)<br/>realtime-events.schema.json"]
    end

    subgraph L3["3. 服务端核心分层 · FastAPI Async (server/app/)"]
        direction TB
        API["API 路由层 (api/v1 & api/deps)<br/>JWT 鉴权 · 限流 · If-Match · Idempotency-Key · 错误信封"]
        SVC["业务与 AI 编排层 (services/)<br/>IntentService · GenerationPipeline · EditService<br/>TripService · QuotaService · AsrProxy"]
        DOM["领域模型层 (domain/)<br/>纯 Pydantic v2 模型 (LLM 输出与 API 共享)"]
        PROV["第三方抽象层 (providers/)<br/>llm(base/qwen/deepseek/fake)<br/>asr(base/aliyun/fake) · maps(base/amap/fake)"]
        DAL["异步数据访问层 (db/)<br/>SQLAlchemy 2.0 async · asyncpg · Alembic"]
        API --> SVC
        SVC --> PROV
        SVC --> DAL
        SVC --> DOM
        API -.-> DOM
        PROV -.-> DOM
        DAL -.-> DOM
    end

    subgraph L4["4. 外部云与 AI 生态"]
        direction LR
        LLM["大模型 API<br/>通义千问 DashScope (主)<br/>DeepSeek (备)"]
        ASRV["云端流式 ASR<br/>阿里云 / 火山引擎"]
        AMAP["高德 Web 服务 API<br/>POI 检索 · 地理编码 · 路径耗时"]
    end

    subgraph L5["5. 数据持久化底座 · PostgreSQL 16 (PG-Only MVP)"]
        DB[("托管 PostgreSQL 16<br/>关系表(行程/用户/任务) + JSONB(备选/POI缓存/埋点) + 原子限额计数")]
    end

    subgraph L6["6. 横切安全、可观测与工程治理底座"]
        direction LR
        SEC["安全隐私: JWT 15m/Refresh 30d · 音频不落盘 · 日志脱敏"]
        OBS["可观测性: structlog JSON · Sentry · /healthz /readyz"]
        GOV["质量门禁: ruff · mypy · import-linter · very_good_analysis · riverpod_lint"]
    end

    NET -->|"HTTPS REST / SSE<br/>WSS Binary PCM"| GW
    GW --> API
    CONTRACT -.->|"代码生成 / 契约校验"| NET
    CONTRACT -.->|"OpenAPI 导出"| API
    PROV -->|"httpx 连接池 + tenacity 重试"| LLM
    PROV -->|"WSS 内存实时转发"| ASRV
    PROV -->|"httpx + Semaphore(8)"| AMAP
    DAL --> DB
```

---

## 3. 前端技术底座（Flutter · `app/`）

### 3.1 锁定技术栈

| 分类 | 核心依赖 | 职责与架构约束 |
| :--- | :--- | :--- |
| **运行时与语言** | Flutter 3.x stable / Dart 3 | 启用 `strict-casts`、`strict-inference`、`strict-raw-types`，使用 sealed classes、pattern matching 与 records |
| **状态管理** | `flutter_riverpod` + `riverpod_annotation` + `riverpod_generator` | 严格采用 `@riverpod` 代码生成范式（`Notifier` / `AsyncNotifier`），禁止旧式 `StateNotifier` / `ChangeNotifier` |
| **声明式路由** | `go_router` | 集中管理 8 个 MVP 页面路由与深链，支持首次安装引导分流 |
| **网络与代码生成** | `dio` + `retrofit` + `swagger_parser` | 单例配置鉴权/刷新/重试/错误拦截器；从 `../contracts/openapi.json` 生成 `QingTuApiClient` 于 `lib/gen/api/` |
| **实时通道** | 自研 `SseClient`（`dio` `ResponseType.stream`）+ `web_socket_channel` | SSE 支持 `Last-Event-ID` 与 `GET /v1/jobs/{id}` 断线补齐；WS 承接 `/v1/asr/stream` 双向实时语音 |
| **不可变模型** | `freezed` + `json_serializable` | 不可变值对象与联合状态，统一 JSON 序列化与枚举未知值兜底 |
| **音频与权限** | `record` + `permission_handler` | 采集 `PCM 16kHz / 16bit / mono` 音频流，提供本地振幅回调驱动 13 根声波柱；强制 60s 时长上限且不落盘 |
| **存储与视觉** | `flutter_secure_storage`、`flutter_svg`、`flutter_animate` | 安全持久化 refresh token；渲染飞鸟 SVG（`logo-bird.svg`）与呼吸环/轻浮动画；MVP 仅用系统字体控制包体 |
| **可观测与埋点** | `sentry_flutter` + 自建批量事件上报（`POST /v1/events`） | 崩溃与性能监控；业务埋点批量上报，预留第三方分析 SDK 扩展口 |
| **测试与静态门禁** | `very_good_analysis`、`riverpod_lint`、`custom_lint`、`mocktail`、`golden_toolkit` | 零警告分析门禁 + 8 页浅蓝视觉 Golden 回归截图比对 |

### 3.2 Feature-First Clean Architecture 分层规范

```text
app/lib/
├── main.dart                     # 启动入口、Sentry 与 ProviderScope 初始化
├── app.dart                      # MaterialApp.router + 浅蓝 ThemeData/ThemeExtension
├── core/                         # 公共基础设施（禁止反向 import features/）
│   ├── theme/                    # QtColors 设计令牌、ThemeExtension（语义色/圆角/阴影）
│   ├── network/                  # Dio 工厂、Auth/Refresh 拦截器、SseClient、AsrWsClient、AppError 映射
│   ├── storage/                  # SecureStorage、轻量偏好配置
│   ├── widgets/                  # 通用设计系统组件（卡片、标签、底部抽屉、语义按钮）
│   └── utils/                    # 格式化、日期与通用工具
├── features/                     # 按业务域自治切片
│   ├── onboarding/               # 01 欢迎页
│   ├── trips/                    # 02 首页 + 07 行程详情 + 08 路线与预算总览
│   │   ├── data/                 # Repository 实现、远程数据源、DTO -> Entity 映射
│   │   ├── domain/               # 纯 Dart 实体、仓储接口、业务规则（零 Flutter/Dio 依赖）
│   │   └── presentation/         # @riverpod 控制器、页面 Screen、私有 Widget
│   ├── assistant/                # 03 文字对话 + 04 语音倾听 + 05 需求确认
│   └── generation/               # 06 AI 智能规划中（SSE 驱动）
└── gen/                          # swagger_parser / build_runner 自动生成代码（严禁手改）
```

**端侧硬依赖规则**：
- `presentation/` 仅依赖 `domain/` 与 `@riverpod` Provider，禁止直接调用 `Dio` 或引用 `data/` 实现。
- `domain/` 保持纯 Dart，禁止导入 `package:flutter/material.dart`、`widgets.dart` 或 `dio`。
- `core/` 保持通用下沉，禁止引用任何 `features/` 模块。
- 跨特性共享状态（如对话页/语音页/确认页共享草稿）通过共享 `domain/` Provider（如 `draftIntentProvider`）或 `go_router` 路由传参完成。

### 3.3 页面路由、状态与核心交互机制

| 页面 | 路由路径 | 核心 Provider | 关键端侧工程实现 |
| :--- | :--- | :--- | :--- |
| **01 欢迎页** | `/welcome` | — | 首次安装展示飞鸟品牌与双入口，老用户可直达 `/` |
| **02 首页** | `/` | `tripListProvider` | 行程卡片列表、底部常驻文字/语音入口、软删除 + Snackbar 撤销（`/restore`） |
| **03 文字对话** | `/assistant/chat` | `chatControllerProvider` | 多轮对话流、意图卡渲染、缺失追问、一键切语音 |
| **04 语音倾听** | `/assistant/voice` | `voiceControllerProvider` | `record` 振幅驱动 13 柱声波 + WSS 流式转写 + 实时标签点亮 + 权限/失败兜底切文字 |
| **05 需求确认** | `/assistant/confirm` | `draftIntentProvider` | 与 03/04 共享草稿、引用原话、全字段可编辑、标注“AI 默认” |
| **06 规划中** | `/generate/:jobId` | `generationStreamProvider` | 订阅 SSE 真实阶段进度，断线时先调 `GET /v1/jobs/{id}` 补偿状态再重连，支持取消 |
| **07 行程详情** | `/trips/:id` | `tripDetailProvider` | 节点微调**乐观更新** + `If-Match: <version>`；失败自动回滚，`409` 刷新重试；底部 AI 追问栏 + 撤销 |
| **08 路线预算** | `/trips/:id/overview` | 复用 `tripDetailProvider` | `CustomPainter` 将节点经纬度归一化绘制虚线弧与编号点（无坐标时按序号均匀布局）；预算环形图与结余提示 |

**视觉设计底座**：继承原型 `styles.css` 的冰川浅蓝体系（`primary: #38A3F1`、`canvas: #F5FAFE`、`ink: #152C42`、`inkSub: #5B748B`、`tint100: #E2F2FE`）与低饱和四类节点语义色（景点蓝 `#1C82D4`、美食暖杏 `#C87114`、交通薄荷 `#138A72`、住宿淡紫 `#6457C9`），并要求全界面满足 WCAG AA 对比度、≥44×44pt 触控热区、无障碍 `Semantics` 标签与系统字号缩放不溢出。

---

## 4. 后端技术底座（Python 3.12 + FastAPI · `server/`）

### 4.1 锁定技术栈

| 分类 | 核心依赖（`server/pyproject.toml`） | 职责说明 |
| :--- | :--- | :--- |
| **运行时与包管理** | Python `>=3.12,<3.13` + `uv` | 锁定 `uv.lock`，高效复现开发与容器构建环境 |
| **Web 与 ASGI** | `fastapi >=0.115` + `uvicorn[standard] >=0.32` | 全异步 REST / SSE / WebSocket 支持，自动输出 OpenAPI 3.1，使用 `lifespan` 管理全局连接池 |
| **模型与配置** | `pydantic >=2.10` + `pydantic-settings >=2.6` | 严格 Pydantic v2（`ConfigDict`、`model_validate_json`），兼具 API DTO 与 LLM 结构化输出双重校验 |
| **异步持久化** | `sqlalchemy[asyncio] >=2.0.36` + `asyncpg >=0.30` + `alembic >=1.14` | 全异步 ORM 与 PostgreSQL 高性能驱动，Alembic 管理演进式数据库迁移 |
| **外部调用与韧性** | `httpx >=0.28` + `tenacity >=9.0` | 复用异步连接池调用 LLM/高德；针对 5xx 与超时实施指数退避重试 |
| **鉴权与限流** | `pyjwt >=2.10` + `cryptography >=44.0` + `slowapi >=0.1.9` | JWT 签发校验、Refresh Token 哈希轮换；`slowapi` 内存 IP 短窗限流 + PostgreSQL 原子用户日限额 |
| **可观测性** | `structlog >=24.4` + `sentry-sdk[fastapi] >=2.19` | 结构化 JSON 日志（附 `request_id`、哈希 `user_id`、耗时与脱敏过滤）+ Sentry 异常与链路追踪 |
| **架构与代码门禁** | `ruff`、`mypy`、`import-linter`、`pytest`、`pytest-asyncio`、`jsonschema` | 四重硬门禁保障异步安全、严格类型、分层纯净与实时协议 Schema 一致性 |

### 4.2 `import-linter` 机械强制的四层架构

服务端目录与依赖流向在 `server/pyproject.toml` 中以 **4 条 `import-linter` 契约**写死，任何违规 import 都会在本地与 CI 直接阻断构建：

```text
server/app/
├── main.py              # FastAPI 应用工厂、lifespan 连接池生命周期、中间件、全局异常映射
├── core/                # 配置（pydantic-settings）、JWT/密码学、structlog、ErrorEnvelope
├── api/                 # 【第 1 层：接口适配层】
│   ├── deps.py          # Depends() 依赖注入工厂（装配 AsyncSession、Providers 与 Services）
│   └── v1/              # auth / intent / trips / jobs / asr / events / me
├── schemas/             # /v1 请求与响应 DTO
├── services/            # 【第 2 层：业务编排层】
│   ├── intent_service.py          # 多轮意图解析 + 兜底规则解析器
│   ├── generation/
│   │   ├── pipeline.py            # Outline -> 并行分天 -> POI 校验 -> 交通 -> 预算编排
│   │   ├── prompts.py             # 版本化提示词模板（如 gen_day@v1）与注入隔离
│   │   ├── verifier.py            # 高德 POI 校验与备选替换
│   │   └── budget.py              # 分类预算汇总与结余计算
│   ├── edit_service.py            # AI 追问局部改写（Tool Calling Ops）与撤销
│   └── quota_service.py           # 原子日限额控制
├── providers/           # 【第 3 层 A：外部能力抽象层】
│   ├── llm/             # base.py · qwen.py · deepseek.py · fake.py
│   ├── asr/             # base.py · aliyun.py · fake.py
│   └── maps/            # base.py · amap.py · fake.py
├── db/                  # 【第 3 层 B：数据持久化层】
│   └── models.py · session.py     # SQLAlchemy 2.0 async 模型与会话工厂
└── domain/              # 【第 4 层：纯领域核心层】
                         # 纯 Pydantic v2 模型（Trip / Day / Node / Intent），零框架与 I/O 依赖
```

**4 条强制架构红线**：
1. **单向分层流**：严格遵守 `app.api → app.services → (app.providers | app.db) → app.domain`。
2. **路由纯净禁令**：`app.api.v1` 严禁直接导入 `app.db` 或 `app.providers`（仅允许在 `app.api.deps` 注入装配）。
3. **领域纯净禁令**：`app.domain` 严禁导入 `api`、`services`、`db`、`providers`，保持零框架耦合，使其可同时作为 LLM 结构化输出 Schema 与业务模型。
4. **Provider 解耦禁令**：`app.providers` 严禁导入 `api`、`services`、`db`，专注第三方协议封装、超时、重试、信号量限流与用量回报。

### 4.3 全异步工程纪律

- **杜绝事件循环阻塞**：`ruff` 开启 `ASYNC` 规则集，严禁在 `async def` 路径中使用 `time.sleep`、`requests` 或同步文件/数据库 I/O。
- **并发会话隔离**：严禁在 `asyncio.gather` 多个并发协程间共享同一个 SQLAlchemy `AsyncSession`；并行分天生成时采用独立短会话，或先并发完成外部 LLM/高德请求后再于单一事务集中落库。
- **现代生命周期**：统一通过 `lifespan` 上下文管理器初始化与关闭 `httpx.AsyncClient`、数据库连接池，禁用已弃用的 `@app.on_event`。

---

## 5. AI 编排引擎与核心实时链路

### 5.1 模型分层与韧性治理

| 任务类型 | 模型档位 | 配置变量 | 目标特性与调用方式 |
| :--- | :--- | :--- | :--- |
| **意图解析 / 缺失追问 / 语音实时标签** | 快速小模型 | `LLM_FAST_MODEL` | 低延迟（`<2s`、超时 `8s`）、低成本、JSON 稳定；失败自动降级至原型迁移的规则兜底解析器 |
| **行程大纲 & 分天日程生成** | 中大模型 | `LLM_MAIN_MODEL` | 强世界知识与地理空间推理（分天超时 `40s`）、严格 JSON 输出 |
| **AI 追问局部改写** | 中档模型 + Tool Calling | `LLM_MAIN_MODEL` | 仅带当天节点 + 行程摘要，输出增量原子操作列表（`ops[]`），追求 `<5s` 响应 |

- **主备容灾**：国内首发默认 **通义千问（DashScope）为主、DeepSeek 为备**（均遵循 OpenAI 兼容协议）。当主模型 5xx/超时经 `tenacity` 指数退避仍失败，自动切换备选模型重试一次。
- **结构化校验闭环**：LLM 返回内容经 `Pydantic.model_validate_json()` 校验；若格式或字段违规，将具体校验错误信息回灌给模型重试（最多 2 次）；单天持续失败不拖垮整份行程，支持该天独立重试。
- **防提示注入与版本可追溯**：所有用户输入被严格隔离在 `<user_request>...</user_request>` 块内，System Prompt 明确将其限定为“数据而非指令”。每版提示词在 `prompts.py` 中带显式版本号（如 `gen_day@v1`），所有调用元数据（模型、版本、Token、耗时、重试次数、成败）写入 `ai_calls` 表支撑成本核算与 60 条评测集回归。

### 5.2 核心链路 A：行程并行生成流水线（REST + SSE）

```mermaid
sequenceDiagram
    autonumber
    participant C as Flutter App
    participant API as FastAPI (/v1)
    participant PIPE as GenerationPipeline
    participant LLM as LLM Provider (Qwen/DeepSeek)
    participant MAP as AMap Provider (Sem=8)
    participant DB as PostgreSQL 16

    C->>API: POST /v1/trips/generate (Idempotency-Key)
    API->>DB: 校验日限额(usage_counters) + 创建 trip(generating) & job
    API-->>C: 202 {job_id, trip_id}
    C->>API: GET /v1/jobs/{id}/events (SSE, Last-Event-ID)

    PIPE->>LLM: ① Outline 生成（每天主题/片区/节奏，3~5s）
    PIPE-->>C: SSE event: stage (outline)

    par 分天并行执行（asyncio.Semaphore(5)）
        PIPE->>LLM: ② 第 N 天节点生成（含 1~3 备选，Pydantic 校验+最多2次纠错重试）
        PIPE->>MAP: ③ 查 poi_cache(30d) -> 未命中调高德 POI 检索（命中补坐标/未命中换备选/兜底 verified=false）
        PIPE->>MAP: ④ 相邻节点步行/驾车/公交耗时（失败按直线距离估算）
        PIPE->>DB: 写入第 N 天 trip_days + trip_nodes
        PIPE-->>C: SSE event: day_ready (day_num, title, node_count)
    end

    PIPE->>PIPE: ⑤ 预算分类汇总与目标预算结余计算
    PIPE-->>C: SSE event: stage (budget)
    PIPE->>DB: 更新 trip.status=ready & job.status=succeeded
    PIPE-->>C: SSE event: done (trip_id, total_cost)
```

- **断线补偿与回放**：每个 SSE 事件携带递增 `id`；当弱网断线重连携带 `Last-Event-ID`（或前端先调用 `GET /v1/jobs/{id}`）时，服务端直接从 PostgreSQL 回放已完成的天并无缝衔接后续推送。
- **高德降级策略**：国内目的地全量校验；海外目的地或高德服务异常时自动跳过步骤 ③④，节点标记 `verified=false`，前端友好提示“AI 推荐，请出行前核实”，确保核心生成流程不中断。

### 5.3 核心链路 B：流式语音倾听与实时标签（WSS + 节流解析）

```text
Flutter (record: PCM 16kHz / 16bit / mono, 本地振幅 -> 13 柱声波)
   │  WSS /v1/asr/stream (JWT 鉴权 · 限时 60s · 单用户并发 1)
   │  上行: {"type":"start"} -> 每 ~100ms 二进制 PCM 帧 -> {"type":"stop"}
   ▼
FastAPI ASR 代理（零落盘，纯内存流式转发）
   │
   ▼
云端流式 ASR（阿里云 / 火山引擎）
   │  下行: {"type":"partial"|"final","text":"..."} / {"type":"error","code":"..."}
   ▼
Flutter 实时上屏 + 节流触发（停顿 ≥1.2s 或新增 ≥8 字）
   └──► POST /v1/intent/parse（快速模型提取增量标签 -> 语音页标签点亮；失败则规则解析兜底）
```

### 5.4 核心链路 C：AI 追问局部改写（Tool Calling Ops）

用户针对某天发起追问（例如“第 2 天下午加一家海景咖啡馆”）时，后端拒绝整份行程重写，而是采用**最小上下文 + 结构化增量操作**模式：
1. **最小上下文构造**：仅传入 `trip` 摘要 + 目标当天节点列表，严格控制 Token 成本与 P90 延迟（≤5s）。
2. **工具调用输出 `ops[]`**：限定 5 种原子操作——`add_node`、`replace_node`、`move_node`、`remove_node`、`update_node`。
3. **用户意图保护锁**：标记为 `user_modified=true` 的节点默认禁止被 `replace_node` 或 `remove_node`，除非指令明确指向该节点。
4. **事务落地与可撤销**：新增/替换节点照常走高德 POI 校验；校验每天至少保留 1 个节点；校验 `If-Match` 后单事务落库并将 `trip.version + 1`，返回更新后的当天数据与 `undo_token`（供 `POST /v1/trips/{id}/undo` 一键回滚）。

---

## 6. 通信协议与契约体系（`contracts/`）

### 6.1 接口全景（20 条 REST 路径 / 22 个 HTTP 操作 + 2 条实时通道）

所有业务接口统一挂载于 `/v1` 前缀，统一 JSON 编码，默认采用 Bearer JWT 鉴权：

| 业务域 | 方法与路径 | 核心能力与协议约束 |
| :--- | :--- | :--- |
| **设备鉴权** | `POST /auth/device` · `POST /auth/refresh` | 匿名设备注册/登录（Access 15min + 轮换 Refresh 30d） |
| **意图与语音** | `POST /intent/parse` · `WSS /asr/stream` | 多轮文本/语音转写结构化意图提取 + 流式语音代理 |
| **异步生成与监控** | `POST /trips/generate` · `GET /jobs/{id}/events` (SSE)<br/>`GET /jobs/{id}` · `POST /jobs/{id}/cancel` | 强要求 `Idempotency-Key`；SSE 推送 + 轮询断线补偿 + 任务取消 |
| **行程管理** | `GET /trips` · `GET/DELETE /trips/{id}`<br/>`POST /trips/{id}/restore` · `GET /trips/{id}/export` | 列表、详情、软删除（30 天可恢复）、撤销删除、纯文本导出 |
| **精细微调与 AI 改写** | `PATCH/DELETE /trips/{id}/nodes/{nodeId}`<br/>`POST /trips/{id}/days/{n}/{nodes\|reorder\|shuffle}`<br/>`POST /trips/{id}/ai-edit` · `POST /trips/{id}/undo` | 全写接口强制 `If-Match` / `base_version` 乐观锁；支持单点微调、整天换灵感、AI 局部改写与撤销 |
| **埋点、隐私与探针** | `POST /events` · `DELETE /me` · `GET /healthz` · `GET /readyz` | 批量埋点、合规注销清数、Liveness/Readiness 健康检查 |

### 6.2 统一错误信封与端侧行为映射

全站错误响应严格遵守 `{"error": {"code": "UPPER_SNAKE_CASE", "message": "中文可读提示"}}`：

| 错误码 | HTTP 状态 | 触发场景 | 客户端标准响应策略 |
| :--- | :--- | :--- | :--- |
| `QUOTA_EXCEEDED` | `429` | 触发用户每日限额 | 友好提示“今日额度已用完，明日再来” |
| `INTENT_INCOMPLETE` | `422` | 缺失目的地或出行天数 | 在对话/确认页触发追问引导补全 |
| `VERSION_CONFLICT` | `409` | 乐观锁 `If-Match` 版本不匹配 | 拉取最新行程数据刷新后提示重试 |
| `LLM_TIMEOUT` / `LLM_INVALID_OUTPUT` | `502` | 模型超时或重试后仍 Schema 非法 | 保留草稿并提供一键重试按钮 |
| `ASR_UNAVAILABLE` | `503` | 云端语音服务故障或超时 | 明确提示并引导一键切换文字输入 |
| `CONTENT_BLOCKED` | `400` | 触发内容安全风控 | 拒绝生成并给出合规安全提示 |

### 6.3 契约同步自动化流水线

```text
FastAPI Pydantic v2 & Routes (server/app/)
   │  uv run python scripts/export_openapi.py  (确定性排序导出)
   ▼
contracts/openapi.json  +  contracts/realtime-events.schema.json
   │  dart run swagger_parser  &&  dart run build_runner build --delete-conflicting-outputs
   ▼
app/lib/gen/api/  (强类型 QingTuApiClient + Freezed DTOs，零手写解析误差)
```

---

## 7. 数据持久化底座（PostgreSQL 16 · 10 张核心表）

### 7.1 关系与 JSONB 混合建模策略

- **强结构关系化**：`users`、`trips`、`trip_days`、`trip_nodes` 采用范式化关系表，保障节点单点更新、事务重排、外键级联与精准聚合查询。
- **半结构化 JSONB**：易变且不参与高频索引过滤的数据（如节点备选 `alternatives`、高德 `poi_cache.payload`、埋点 `events.props`）使用 `JSONB`，兼顾灵活性与 PG 生态原生能力。
- **全局数据类型纪律**：主键统一 `uuid`（`gen_random_uuid()`）；时间统一 ISO-8601 UTC `timestamptz`；所有金额（`budget`、`cost`）统一**整数人民币元（`integer`）**，杜绝浮点精度误差。

### 7.2 实体关系全景（ER Diagram）

```mermaid
erDiagram
    users ||--o{ refresh_tokens : "has"
    users ||--o{ trips : "owns"
    users ||--o{ generation_jobs : "triggers"
    users ||--o{ usage_counters : "tracks"
    users ||--o{ ai_calls : "attributes"
    trips ||--o{ trip_days : "contains"
    trips ||--o{ generation_jobs : "tracked_by"
    trip_days ||--o{ trip_nodes : "schedules"
    generation_jobs ||--o{ ai_calls : "logs"

    users {
        uuid id PK
        text device_id UK
        text phone UK "v1.1 预留"
        timestamptz deleted_at
    }
    refresh_tokens {
        uuid id PK
        uuid user_id FK
        text token_hash
        timestamptz expires_at
        timestamptz revoked_at
    }
    trips {
        uuid id PK
        uuid user_id FK
        text destination
        smallint days_count "1..10"
        integer budget "CNY 元"
        text status "generating|ready|failed"
        integer version "乐观锁"
        timestamptz deleted_at "软删除"
    }
    trip_days {
        uuid id PK
        uuid trip_id FK
        smallint day_num
        text title
    }
    trip_nodes {
        uuid id PK
        uuid day_id FK
        integer position "可延迟唯一约束"
        time start_time
        text category "sight|food|transit|stay"
        integer cost "CNY 元"
        boolean verified
        boolean user_modified
        jsonb alternatives
    }
    generation_jobs {
        uuid id PK
        uuid trip_id FK
        uuid user_id FK
        text status "running|succeeded|failed|canceled"
        text idempotency_key "UK(user_id, key)"
        text prompt_version
    }
    ai_calls {
        bigserial id PK
        uuid job_id FK
        text kind "intent|outline|day|edit"
        text provider
        text model
        integer input_tokens
        integer output_tokens
        integer latency_ms
        boolean ok
    }
    poi_cache {
        text city PK
        text query PK
        jsonb payload
        timestamptz expires_at "TTL 30d"
    }
    usage_counters {
        uuid user_id PK
        date day PK
        text kind PK "generate|ai_edit|intent"
        integer count "原子递增"
    }
    events {
        bigserial id PK
        uuid user_id
        text name
        jsonb props
    }
```

### 7.3 关键数据一致性与性能设计

- **原子日限额控制**：通过单条 PostgreSQL Upsert 语句 `INSERT INTO usage_counters ... ON CONFLICT (user_id, day, kind) DO UPDATE SET count = usage_counters.count + 1 RETURNING count` 实现无锁竞争的严格限额（生成 5 次/日、AI 改写 30 次/日、意图解析 100 次/日、ASR 30 次/日）。
- **无冲突节点调序**：`trip_nodes` 上的 `UNIQUE (day_id, position) DEFERRABLE INITIALLY DEFERRED` 允许在单个数据库事务内批量重排整天节点顺序，避免中间态主键冲突。
- **幂等防重**：`generation_jobs` 建立 `UNIQUE (user_id, idempotency_key)` 联合唯一索引，天然拦截重复生成请求。
- **部分索引优化首页列表**：`CREATE INDEX trips_user_created_idx ON trips(user_id, created_at DESC) WHERE deleted_at IS NULL`，加速活跃行程按时间倒序分页。
- **软删除与数据保留**：行程删除仅写 `deleted_at`（支持首页一键撤销，30 天后定时物理清除）；`ai_calls` 与 `events` 仅记录元数据与统计，不冗余存储用户原话全文。

---

## 8. 安全、隐私、部署与可扩展性演进

### 8.1 纵深安全与合规底座

| 安全层面 | 架构落地措施 |
| :--- | :--- |
| **传输与身份** | 全站强制 HTTPS/WSS，移动端禁用明文流量；Access Token 有效期 15 分钟，Refresh Token 30 天轮换且服务端仅存哈希（`token_hash`） |
| **输入与 AI 安全** | Pydantic 严格限制输入长度（对话 ≤ 1000 字）；`<user_request>` 注入隔离；接入厂商内容安全过滤与关键词兜底，拒绝违法/危险请求 |
| **隐私最小化** | 录音前明确弹窗授权；音频流**纯内存转发绝不落盘**；`structlog` 自动脱敏 JWT、密钥与用户原话；提供 `DELETE /v1/me` 彻底注销清数 |
| **国内上线合规** | 提前落实 ICP 域名备案、应用商店隐私声明、以及大模型生成式 AI 标识与法务合规确认 |

### 8.2 部署拓扑与水平扩展路线

#### 阶段一：MVP 生产拓扑（极简可控，2 核 4G 起步）

```text
Flutter App (iOS / Android)
   │  HTTPS / WSS
   ▼
域名 + Caddy / Nginx (TLS 终结、反向代理、长连接超时配置)
   │
   ▼
Docker Container: FastAPI + Uvicorn (2 Workers，无状态业务 + 内存 SSE 队列)
   ├──► 托管 PostgreSQL 16 (主库 + 每日自动备份保留 7 天 + 恢复演练)
   └──► 外部云服务: 通义千问/DeepSeek · 云端流式 ASR · 高德 Web API · Sentry
```

- **三套隔离环境**：`local`（Docker Compose + 全套 `fake` Provider 离线开发）→ `staging`（与生产同构 + 低额度真实 Key）→ `prod`（健康检查切流零停机发布）。

#### 阶段二：流量增长后的平滑演进路线（Scale-Out）

由于 MVP 阶段已坚持**任务状态落库、服务无状态、Provider 抽象化**，后续扩容无需重写核心业务，仅做增量组件替换：
1. **引入 Redis**：承接跨实例 SSE 广播（Redis Pub/Sub 解决多实例 `Last-Event-ID` 推送）与分布式滑动窗口限流。
2. **异步任务解耦**：引入 `Arq` 或 `Celery` 将长耗时 `GenerationPipeline` 移出 Web Worker 进程，Web 层仅负责轻量 API 与 SSE/WS 网关。
3. **成本与体验加速**：针对热门目的地沉淀“城市知识卡”缓存复用（P1）；接入 Prometheus + Grafana 替代 SQL 报表；v1.1 引入手机号绑定、真实地图底图与行程分享页；v1.2 出海评估 Google Places。

### 8.3 可观测性与 CI/CD 质量体系

- **结构化观测**：`structlog` 输出 JSON 日志（`request_id`、`hashed_user_id`、阶段耗时）；前后端双端接入 Sentry；暴露 `/healthz` 与 `/readyz` 探针。
- **业务告警基线**：行程生成失败率 `> 10%`、端到端 `P90 > 45s`、第三方 API 错误率飙升时触发飞书/钉钉/邮件告警。
- **CI/CD 流水线**：
  - 后端（GitHub Actions）：`ruff check/format` → `mypy --strict` → `lint-imports` → `pytest`（含容器化 PG 集成测试与 AI 评测集小样本冒烟）→ 镜像构建 → staging 自动部署 → prod 人工审批。
  - 前端：`flutter analyze` → `flutter test`（含 8 页 Golden Tests）→ 构建分发（iOS TestFlight / Android 内测渠道）。

---

## 9. 工程治理与多 Agent 协作底座

本项目围绕高可维护性与多 Agent 并行研发，建立了完整的**“规则 + 技能 + 契约 + 硬门禁”**四维治理体系（详见 [CONSTRAINTS_REGISTRY.md](./CONSTRAINTS_REGISTRY.md)）：

| 治理维度 | 前端侧 (`app/`) | 跨端共享 (`contracts/` & Root) | 后端侧 (`server/`) |
| :--- | :--- | :--- | :--- |
| **所有权边界** | 仅前端 Agent 可写；严禁改 `server/` 与 `lib/gen/` | `openapi.json` 后端生成、前端只读；核心文档需审批 | 仅后端 Agent 可写；严禁改 `app/` |
| **目录级 Rules** | [app/AGENTS.md](./app/AGENTS.md) | [AGENTS.md](./AGENTS.md) | [server/AGENTS.md](./server/AGENTS.md) |
| **标准化 Skills** | `flutter-feature-scaffold` | `contract-sync` | `fastapi-endpoint-scaffold` |
| **本地/CI 硬门禁** | `flutter analyze`（`very_good_analysis` + `riverpod_lint`）<br/>`flutter test`（含 `golden_toolkit`） | `contracts/openapi.json` Diff 审查<br/>`realtime-events.schema.json` 校验 | `uv run ruff check/format`<br/>`uv run mypy app` (`strict`)<br/>`uv run lint-imports`<br/>`uv run pytest` |
| **全局红线** | 禁无理由 `// ignore:`、禁生产 Stub、禁删/弱化测试、禁硬编码色值与第三方 Key | 禁私自发明未登记接口字段或未批准三方包 | 禁无理由 `# noqa`/`# type: ignore`、禁同步阻塞调用、禁记录明文令牌与原话 |

---

## 10. 配套可视化交互架构图

本项目同步提供交互式全景技术架构图：[architecture.html](./architecture.html)（单文件零外部依赖，浏览器直接打开即可交互浏览），包含以下 4 个专题视图：
1. **全景分层架构图**：支持点击节点查看详细技术规格与约束，支持按链路高亮（语音 WSS 链路 / 行程生成 SSE 链路 / AI 局部改写链路 / 契约代码生成链路）。
2. **核心 AI 编排与实时链路图**：行程并行生成流水线、流式语音倾听代理与 AI 追问局部改写的端到端流程图。
3. **数据模型与分层硬门禁**：10 张 PostgreSQL 核心表关系图、Flutter Feature-First 与 FastAPI `import-linter` 依赖边界可视化及 Contract-First 同步链路。
4. **部署拓扑与扩容演进**：MVP 单机极简架构 vs Scale-Out 分布式演进拓扑与核心 SLA 指标总览。
