---
description: Backend Agent constraints for QingTu FastAPI service (Python 3.12, async SQLAlchemy 2.0, Pydantic v2, strict layered architecture).
---

# QingTu Backend Agent Rules (`server/`)

> Inherits global rules from [../AGENTS.md](../AGENTS.md). Architecture source: [../TECH_SPEC.md](../TECH_SPEC.md) Sections 4–10.

## 1. Locked Tech Stack

Do NOT introduce alternative frameworks, ORMs, or Redis/Celery in MVP without explicit user approval:
- **Runtime & Package Manager**: Python 3.12 + `uv` (`uv.lock` committed to Git).
- **Web Framework**: FastAPI + Uvicorn (full async).
- **Validation & Settings**: Pydantic v2 + `pydantic-settings`.
- **Database & Migrations**: PostgreSQL 16 + SQLAlchemy 2.0 async + `asyncpg` + Alembic.
- **HTTP & Resilience**: `httpx.AsyncClient` (pooled) + `tenacity` (exponential backoff for 5xx/timeouts only).
- **Auth & Rate Limiting**: `pyjwt` + `cryptography`; daily quotas via atomic PostgreSQL `INSERT ... ON CONFLICT DO UPDATE` (`usage_counters`), short-window IP limit via `slowapi`.
- **Observability**: `structlog` (JSON with `request_id`, hashed `user_id`, latency) + `sentry-sdk`.
- **Quality & Architecture Gates**: `ruff`, `mypy`, `import-linter`, `pytest`, `pytest-asyncio`.

## 2. Strict Layered Architecture (Enforced by `import-linter`)

```text
server/app/
├── main.py                # App factory, lifespan, middleware, exception handlers, router mounting
├── core/                  # Config (pydantic-settings), JWT/security, structlog, unified ErrorEnvelope
├── api/
│   ├── deps.py            # FastAPI Depends() factories wiring DB sessions & providers into services
│   └── v1/                # auth.py, intent.py, trips.py, jobs.py, asr.py, events.py, me.py
├── domain/                # Pure Pydantic v2 domain models (shared by LLM structured output & API)
├── schemas/               # Request / Response DTOs for /v1 endpoints
├── services/              # Business orchestration (intent, generation pipeline, edit, quota, trips)
├── providers/             # Third-party abstractions (llm/, asr/, maps/) — EVERY provider has base.py + fake.py
└── db/                    # SQLAlchemy 2.0 async ORM models & session management
```

### Hard Boundary Rules
1. `api/v1/*.py` MUST ONLY validate requests, enforce auth/headers, call `services/`, and return schemas. NEVER write SQL queries, business logic, or direct third-party calls in route handlers.
2. `services/` holds orchestration and depends ONLY on `providers/*/base.py` abstractions (never hardcode concrete Qwen/DeepSeek/AMap/Aliyun implementations inside business logic).
3. `providers/` encapsulates timeouts, retries (`tenacity`), concurrency semaphores (e.g., AMap semaphore=8), error mapping, and `ai_calls` telemetry. Every provider MUST ship a deterministic `fake.py` for offline dev and tests.
4. `domain/` MUST remain pure (no `api/`, `services/`, `db/`, or `providers/` imports).

## 3. FastAPI, Async & Pydantic v2 Discipline

1. **Async vs. Sync Safety**:
   - NEVER call blocking I/O (`time.sleep`, `requests`, sync file/DB I/O) inside `async def` routes or services.
   - NEVER share a single SQLAlchemy `AsyncSession` across concurrent `asyncio.gather` tasks; allocate independent sessions per concurrent worker or gather external HTTP calls first and persist sequentially in one transaction.
   - Always use `lifespan` async context manager in `main.py` — NEVER use deprecated `@app.on_event("startup"/"shutdown")`.
2. **Pydantic v2 Only**:
   - Use `model_config = ConfigDict(...)`, `@field_validator`, `@model_validator`, `.model_validate_json()`, `.model_dump()`.
   - NEVER use legacy Pydantic v1 patterns (`class Config:`, `@validator`, `.dict()`, `.parse_raw()`).
3. **Database & Transactions**:
   - Use `uuid` PKs (`gen_random_uuid()`), `timestamptz` UTC timestamps, integer CNY yuan for costs.
   - Reordering `trip_nodes.position` runs inside a single transaction using the `DEFERRABLE INITIALLY DEFERRED` unique constraint.
   - Mutations on trips/nodes MUST check `If-Match` / `base_version` and raise `409 VERSION_CONFLICT` on mismatch.
   - Soft deletes write `deleted_at` only; queries on active trips MUST filter `deleted_at IS NULL`.
   - Daily quota increments MUST be atomic (`INSERT ... ON CONFLICT DO UPDATE SET count = count + 1 RETURNING count`) and raise `429 QUOTA_EXCEEDED` when exceeded.
4. **Unified Errors**:
   - Raise domain exceptions mapped centrally in `app/core/errors.py` to `{"error": {"code": "...", "message": "..."}}` matching `contracts/openapi.json`.

## 4. AI Pipeline, ASR & Security Constraints

1. **Prompt Versioning & Injection Isolation**:
   - Store all prompts in `app/services/generation/prompts.py` with explicit versions (e.g., `gen_day@v1`) and log `prompt_version` into `ai_calls` and `generation_jobs`.
   - Always isolate untrusted user text inside `<user_request>...</user_request>` tags with system instructions treating block contents strictly as data, never executable instructions.
   - Validate all LLM outputs with `Pydantic.model_validate_json`; feed validation errors back for at most **2 retries**, then fall back to the backup model once.
2. **Generation Concurrency & Resilience**:
   - Parallel day generation MUST cap concurrency at **5** (`asyncio.Semaphore(5)`).
   - SSE `/v1/jobs/{id}/events` emits incremental event `id`s and replays already-completed days from DB when a client reconnects with `Last-Event-ID`.
   - If AMap is unavailable, degrade gracefully: skip POI verification/transit and mark nodes `verified=false`.
3. **ASR & Privacy**:
   - `/v1/asr/stream` enforces JWT auth, max 60s per stream, max 1 concurrent connection per user, and NEVER saves raw audio.
   - `structlog` MUST NEVER log JWTs, API keys, or full raw user transcripts.

## 5. Backend "Never" List

- **NEVER** edit files under `app/`.
- **NEVER** hardcode API keys, secrets, or model pricing in source code.
- **NEVER** bypass `import-linter` or add `# type: ignore` / `# noqa` without an inline justification.
- **NEVER** change any `/v1` request/response schema without re-running `scripts/export_openapi.py` and verifying `../contracts/openapi.json`.

## 6. Mandatory Verification Commands

Run all commands inside `server/` before marking any backend task complete:
```bash
uv run ruff check .
uv run ruff format --check .
uv run mypy app
uv run lint-imports
uv run pytest
```
If any route or schema changed, also run:
```bash
uv run python scripts/export_openapi.py
```
