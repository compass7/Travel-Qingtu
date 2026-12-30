# 晴途 QingTu · 约束生态与依赖记录表

> 记录版本：v0.1 · 日期：2026-12-14  
> 关联文档：[AGENTS.md](./AGENTS.md) · [PRD.md](./PRD.md) · [TECH_SPEC.md](./TECH_SPEC.md)  
> 目的：集中登记本项目多 Agent 协作所依赖的**本地规则（Rules）、技能（Skills）、契约文件、硬校验门禁、外部开源 AI 插件/规则库，以及前后端所有核心包**，便于版本追踪、团队共享与 Week 1 初始化。

---

## 1. 本仓库内置 Rules（始终按目录作用域生效）

Antigravity、Cursor、Codex、Claude Code 均支持分层自动发现 `AGENTS.md`（单文件控制在 24 KB 以内）。

| 文件路径 | 类型 | 生效范围 / 所属 Agent | 核心约束内容 | 状态 |
| :--- | :--- | :--- | :--- | :--- |
| [AGENTS.md](./AGENTS.md) | Root Rule | 全仓库 / 所有 Agent | Monorepo 目录所有权边界、契约驱动交接机制、统一错误结构、并发/幂等规则、全局禁令、交付前门禁 | ✅ 已创建 |
| [app/AGENTS.md](./app/AGENTS.md) | Frontend Rule | `app/` / 前端 Agent | Flutter 3.x + Riverpod `@riverpod` 代码生成、Feature-First 依赖边界、浅蓝设计令牌、SSE 断线补偿、乐观更新回滚、无障碍与 Golden 测试 | ✅ 已创建 |
| [server/AGENTS.md](./server/AGENTS.md) | Backend Rule | `server/` / 后端 Agent | Python 3.12 + FastAPI 全异步、Pydantic v2、`lifespan`、`api→services→providers/db` 四层边界、提示词版本与防注入隔离、日志脱敏 | ✅ 已创建 |

---

## 2. 本仓库内置 Skills（按需渐进式加载）

遵循 Agent Skills 标准，放置于 `.agents/skills/<name>/SKILL.md`，Antigravity 会自动发现并按场景按需加载。

| Skill 名称 | 文件路径 | 适用 Agent | 触发场景与作用 | 状态 |
| :--- | :--- | :--- | :--- | :--- |
| `contract-sync` | [.agents/skills/contract-sync/SKILL.md](./.agents/skills/contract-sync/SKILL.md) | 后端 & 前端 | 后端改完 Schema 后导出 `contracts/openapi.json`，前端运行 `swagger_parser` + `build_runner` 同步生成 Dio/Freezed 客户端 | ✅ 已创建 |
| `flutter-feature-scaffold` | [.agents/skills/flutter-feature-scaffold/SKILL.md](./.agents/skills/flutter-feature-scaffold/SKILL.md) | 前端 Agent | 在 `app/lib/features/` 下按 Feature-First 创建 `data/domain/presentation`、Riverpod 控制器、单元测试与 Golden 测试的标准流程 | ✅ 已创建 |
| `fastapi-endpoint-scaffold` | [.agents/skills/fastapi-endpoint-scaffold/SKILL.md](./.agents/skills/fastapi-endpoint-scaffold/SKILL.md) | 后端 Agent | 按 `domain/schemas → providers(base+fake) → services → api/deps → api/v1` 新增 `/v1` 接口并过 `ruff/mypy/import-linter/pytest` 与导出 OpenAPI | ✅ 已创建 |

---

## 3. 契约文件与硬校验门禁配置

| 文件路径 | 类型 | 所属侧 | 作用说明 | 状态 |
| :--- | :--- | :--- | :--- | :--- |
| [contracts/README.md](./contracts/README.md) | 契约说明 | 跨端共享 | 前后端契约唯一真相源规则与破坏性变更通知协议 | ✅ 已创建 |
| [contracts/openapi.json](./contracts/openapi.json) | REST 契约 | 后端生成 / 前端只读 | 基于 `TECH_SPEC.md` 第 9 节生成的 OpenAPI 3.1 初始基线，后端建好 `app/main.py` 后由脚本自动覆盖 | ✅ 已创建（初始基线） |
| [contracts/realtime-events.schema.json](./contracts/realtime-events.schema.json) | 实时协议 Schema | 跨端共享 | JSON Schema (Draft 2020-12)，严格约束 SSE `/v1/jobs/{id}/events` 与 WS `/v1/asr/stream` 消息体 | ✅ 已创建 |
| [app/analysis_options.yaml](./app/analysis_options.yaml) | 前端硬门禁 | 前端 `app/` | 集成 `very_good_analysis` + `riverpod_lint` + Dart 严格类型检查，排除生成文件 | ✅ 已创建 |
| [app/swagger_parser.yaml](./app/swagger_parser.yaml) | 代码生成配置 | 前端 `app/` | 读取 `../contracts/openapi.json`，生成 `lib/gen/api`（Dio + Freezed） | ✅ 已创建 |
| [server/pyproject.toml](./server/pyproject.toml) | 后端依赖与硬门禁 | 后端 `server/` | 声明运行/开发依赖，并内置 `ruff`（含 `ASYNC`/`FAST`/`S`）、`mypy --strict` + Pydantic 插件、`import-linter` 分层禁令、`pytest-asyncio` | ✅ 已创建 |
| [server/scripts/export_openapi.py](./server/scripts/export_openapi.py) | 契约导出脚本 | 后端 `server/` | 确定性导出 FastAPI `app.openapi()` 到 `../contracts/openapi.json` | ✅ 已创建 |

---

## 4. 外部开源 AI 插件、Skills、Rules 与编排框架清单

下列开源仓库为本项目约束体系的灵感来源或可选扩展包；核心规范已内化到本仓库的 `AGENTS.md` 与 `.agents/skills/` 中，需要时可按命令直接安装同步。

| 名称 / 仓库 | 分类 | 目标端 | 用途说明 | 安装 / 使用方式 | 当前状态 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| [flutter/agent-plugins](https://github.com/flutter/agent-plugins) | AI Plugin / Skills | Flutter | Flutter 官方维护的 Agent 插件、Widget/集成测试技能与 MCP 指南 | 参考仓库 README 接入 IDE/Agent | 📌 推荐按需安装 |
| [evanca/flutter-ai-rules](https://github.com/evanca/flutter-ai-rules) | AI Rules / Skills | Flutter | 跨工具（Antigravity/Cursor/Claude/Codex）的 Flutter & Dart 3 & Riverpod 模块化规则 | `npx skills add evanca/flutter-ai-rules` | ✅ 核心规则已内化至 `app/AGENTS.md` |
| [zakariaf/Flutter-Skills](https://github.com/zakariaf/Flutter-Skills) | Agent Skills | Flutter | 专注 Feature-First、Riverpod 3.x、路由与测试的工程技能包 | 按需复制/安装至 `.agents/skills/` | ✅ 核心规则已内化至 `app/AGENTS.md` |
| [VeryGoodOpenSource/vgv-ai-flutter-plugin](https://github.com/VeryGoodOpenSource/vgv-ai-flutter-plugin) | AI Plugin | Flutter | VGV 企业级 Flutter AI 约束插件（Clean Architecture、无障碍、测试规范） | 参考仓库接入或与 `very_good_analysis` 联用 | ✅ 核心规则已内化至 `app/AGENTS.md` |
| [zhanymkanov/fastapi-best-practices](https://github.com/zhanymkanov/fastapi-best-practices) | 架构规范参考 | FastAPI | FastAPI 生产级架构与异步实践圣经 | 作为后端架构评审参考基准 | ✅ 核心规则已内化至 `server/AGENTS.md` |
| [ofershap/fastapi-best-practices](https://github.com/ofershap/fastapi-best-practices) | Agent Skills | FastAPI | 专为 AI Agent 封装的 FastAPI 技能（强制 Pydantic v2、`lifespan`、`Depends()`） | `npx skills add ofershap/fastapi-best-practices` | ✅ 核心规则已内化至 `server/AGENTS.md` |
| [imwilzap/agent-rules-kit-lite](https://github.com/imwilzap/agent-rules-kit-lite) | AI Rules | FastAPI | 防 AI 常见异步/Session/Pydantic 混用坑的规则模板 | 参考 `AGENTS.md` 模板 | ✅ 核心规则已内化至 `server/AGENTS.md` |
| [fastapi/full-stack-fastapi-template](https://github.com/fastapi/full-stack-fastapi-template) | 官方脚手架参考 | FastAPI | 官方全栈模板（Docker、Alembic、Pytest、CI、OpenAPI 导出实践） | Week 1 搭 `server/` 骨架时按需参照 | 📌 脚手架参考 |
| [github/spec-kit](https://github.com/github/spec-kit) | SDD 规范驱动工具 | 多 Agent 流程 | GitHub 官方 `/specify` → `/plan` → `/tasks` 规范驱动开发工具包 | 按需在仓库初始化 | 📌 可选流程扩展 |
| [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec) | SDD 增量规范引擎 | 多 Agent 流程 | 用 `ADDED/MODIFIED/REMOVED` 管理迭代期 Spec 变更 | MVP 后迭代期可选引入 | 📌 可选流程扩展 |
| [bmad-code-org/BMAD-METHOD](https://github.com/bmad-code-org/BMAD-METHOD) | 多角色编排方法论 | 多 Agent 流程 | Architect / Dev / QA 多角色上下文隔离与质量门禁方法论 | 参考思想（已融入根 `AGENTS.md`） | ✅ 方法论已吸收 |
| [obra/superpowers](https://github.com/obra/superpowers) | Agent 工程技能集 | 多 Agent 流程 | Git worktree 隔离、TDD、子 Agent 任务单与防上下文腐化实践 | 参考思想（可配合 `/teamwork` 使用） | ✅ 方法论已吸收 |
| [PatrickJS/awesome-cursorrules](https://github.com/PatrickJS/awesome-cursorrules) | Rules 索引库 | 全栈 | 社区 `.mdc` 规则索引大全，查漏补缺用 | 按需检索参考 | 📌 资料参考 |

---

## 5. 前端包清单（Flutter / Dart — 待 Week 1 `flutter create` 写入 `app/pubspec.yaml`）

### 5.1 约束、校验、代码生成与测试包（`dev_dependencies`）

| 包名 | 来源 / 仓库 | 用途 | 对应配置 |
| :--- | :--- | :--- | :--- |
| `very_good_analysis` | [VeryGoodOpenSource/very_good_analysis](https://github.com/VeryGoodOpenSource/very_good_analysis) | 极严格的 Dart/Flutter 静态分析规则集 | `app/analysis_options.yaml` |
| `riverpod_lint` | [rrousselGit/riverpod](https://github.com/rrousselGit/riverpod) | Riverpod 专属 Lint（强制代码生成范式、防 `ref` 误用） | `app/analysis_options.yaml` |
| `custom_lint` | `pub.dev` | 运行 `riverpod_lint` 所需的 analyzer 插件宿主 | `app/analysis_options.yaml` |
| `swagger_parser` | [Carapacik/swagger_parser](https://github.com/Carapacik/swagger_parser) | 从 `contracts/openapi.json` 生成 Dio 客户端与 Freezed 模型 | `app/swagger_parser.yaml` |
| `build_runner` | `pub.dev` | 执行 `riverpod_generator`、`freezed`、`json_serializable` 代码生成 | 命令行门禁 |
| `riverpod_generator` | [rrousselGit/riverpod](https://github.com/rrousselGit/riverpod) | 生成 `@riverpod` 注解对应的类型安全 Provider | `app/AGENTS.md` |
| `freezed` | `pub.dev` | 生成不可变数据类与联合状态类 | `app/AGENTS.md` |
| `json_serializable` | `pub.dev` | 生成 JSON 序列化/反序列化代码 | `app/swagger_parser.yaml` |
| `mocktail` | `pub.dev` | 无代码生成的强类型单元测试 Mock 工具 | `TECH_SPEC.md` 第 12 节 |
| `golden_toolkit` | `pub.dev` | 8 页浅蓝视觉回归截图比对（Golden Test） | `TECH_SPEC.md` 第 12 节 |
| `flutter_test` / `integration_test` | Flutter SDK | 单元/组件/端到端集成测试 | `app/AGENTS.md` |

### 5.2 运行时业务包（`dependencies`，与 `TECH_SPEC.md` 3.1 对齐）

| 包名 | 用途 |
| :--- | :--- |
| `flutter_riverpod` + `riverpod_annotation` | 状态管理与 `@riverpod` 注解 |
| `go_router` | 声明式路由与深链（8 个 MVP 页面） |
| `dio` | HTTP 客户端、统一拦截器（鉴权/刷新/错误映射）及 `ResponseType.stream` SSE 解析 |
| `retrofit` | `swagger_parser` 生成 Dio API 客户端时所需的注解依赖 |
| `freezed_annotation` + `json_annotation` | Freezed 与 JSON 序列化运行时注解 |
| `web_socket_channel` | `/v1/asr/stream` 语音流 WebSocket 客户端 |
| `record` | PCM 16kHz/16bit/mono 流式录音与振幅回调 |
| `permission_handler` | 麦克风权限申请与引导 |
| `flutter_secure_storage` | 安全存储 refresh token |
| `flutter_svg` | 渲染 `logo-bird.svg` 及图标 |
| `flutter_animate` | 呼吸环、飞鸟轻浮等动效 |
| `sentry_flutter` | 崩溃与性能上报 |

---

## 6. 后端包清单（Python 3.12 / FastAPI — 已写入 `server/pyproject.toml`）

### 6.1 约束、校验、架构门禁与测试包（`dependency-groups.dev`）

| 包名 | 版本约束 | 来源 / 仓库 | 用途 |
| :--- | :--- | :--- | :--- |
| `ruff` | `>=0.8.0,<1.0.0` | [astral-sh/ruff](https://github.com/astral-sh/ruff) | 代码格式化 + Lint（已开启 `ASYNC` 防阻塞、`FAST` FastAPI 规则、`S` 安全规则） |
| `mypy` | `>=1.13.0,<2.0.0` | `python/mypy` | `strict = true` 静态类型检查 + `pydantic.mypy` 插件 |
| `import-linter` | `>=2.1.0,<3.0.0` | [import-linter/import-linter](https://github.com/import-linter/import-linter) | **架构分层硬门禁**：强制 `api → services → providers/db → domain`，禁止 `api/v1` 直接 import `db` 或 `providers` |
| `pytest` | `>=8.3.0,<9.0.0` | `pytest-dev/pytest` | 单元、集成与 AI 评测测试框架 |
| `pytest-asyncio` | `>=0.24.0,<1.0.0` | `pytest-dev/pytest-asyncio` | 异步测试支持（`asyncio_mode = "auto"`） |
| `jsonschema` | `>=4.23.0,<5.0.0` | `python-jsonschema/jsonschema` | 在测试中用 `contracts/realtime-events.schema.json` 校验 SSE 与 WS 载荷 |

### 6.2 运行时业务包（`project.dependencies`，与 `TECH_SPEC.md` 4.1 对齐）

| 包名 | 版本约束 | 用途 |
| :--- | :--- | :--- |
| `fastapi` | `>=0.115.0,<1.0.0` | 异步 Web 框架、自动生成 OpenAPI 3.1 |
| `uvicorn[standard]` | `>=0.32.0,<1.0.0` | ASGI 服务器（含 WebSocket 与 uvloop/httptools） |
| `pydantic` + `pydantic-settings` | `>=2.10.0` / `>=2.6.0` | Pydantic v2 模型校验、LLM 结构化输出校验与环境变量配置 |
| `sqlalchemy[asyncio]` + `asyncpg` | `>=2.0.36` / `>=0.30.0` | SQLAlchemy 2.0 全异步 ORM + PostgreSQL 异步驱动 |
| `alembic` | `>=1.14.0,<2.0.0` | 数据库 Schema 迁移 |
| `httpx` | `>=0.28.0,<1.0.0` | 异步连接池 HTTP 客户端（调用大模型与高德 API） |
| `tenacity` | `>=9.0.0,<10.0.0` | 外部调用指数退避重试（仅 5xx / 超时） |
| `pyjwt` + `cryptography` | `>=2.10.0` / `>=44.0.0` | JWT 签发校验与令牌哈希 |
| `slowapi` | `>=0.1.9,<1.0.0` | IP 级短窗口限流 |
| `structlog` | `>=24.4.0,<26.0.0` | JSON 结构化日志（带 `request_id` 与脱敏） |
| `sentry-sdk[fastapi]` | `>=2.19.0,<3.0.0` | 后端异常与性能监控 |

---

## 7. Week 1 初始化执行清单

当正式开始建代码骨架时，按以下顺序激活硬门禁：

```bash
# 1. 初始化后端环境（依赖 uv + Python 3.12）
cd server
uv sync
uv run ruff check .
uv run mypy app          # 建好 server/app/ 后运行
uv run lint-imports      # 建好 server/app/ 分层包后运行
uv run pytest

# 2. 初始化 Flutter 工程（保留已建好的 app/AGENTS.md、analysis_options.yaml、swagger_parser.yaml）
cd ../app
flutter create . --org com.qingtu --project-name qingtu_app --platforms ios,android
# 按第 5 节补齐 pubspec.yaml 后执行：
flutter pub get
dart run swagger_parser
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test

# 3. （可选）按需安装外部开源 Agent Skills 到本仓库
# npx skills add evanca/flutter-ai-rules
# npx skills add ofershap/fastapi-best-practices
```

---

## 8. 变更登记规范

后续任何 Agent 或开发者若发生以下变更，**必须同步更新本文件**：
1. 新增/升级/删除任何约束类依赖包（Lint、静态检查、代码生成、架构门禁）。
2. 新增/修改 `.agents/skills/` 或各目录 `AGENTS.md`。
3. 引入新的外部开源 Rules / Skills / MCP 插件。
