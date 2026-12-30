---
name: fastapi-endpoint-scaffold
description: >-
  Use this skill when adding or modifying a FastAPI /v1 endpoint under server/app/
  to enforce layered architecture (api -> services -> providers/db), Pydantic v2,
  unified error envelopes, import-linter compliance, and OpenAPI contract export.
---

# FastAPI Endpoint Scaffold Runbook

Follow these steps whenever adding or updating a backend endpoint under `server/app/`.

## 1. Confirm Contract & Architecture First
1. Check `TECH_SPEC.md` Section 9 and `contracts/openapi.json` for exact path, HTTP status codes, headers (`Idempotency-Key`, `If-Match`), and error codes.
2. Check `server/AGENTS.md` for layer boundaries and async rules.

## 2. Implement Bottom-Up Across Layers
1. **Domain / Schemas** (`server/app/domain/` & `server/app/schemas/`):
   - Define strict Pydantic v2 models (`ConfigDict(extra="forbid")` on request DTOs where appropriate).
   - Keep `domain/` free of FastAPI/SQLAlchemy/provider imports.
2. **Providers** (`server/app/providers/<kind>/`):
   - If third-party I/O is needed, add/update `base.py` interface AND a deterministic `fake.py` implementation first.
3. **Service** (`server/app/services/`):
   - Put all business logic, transactions, version checks (`409 VERSION_CONFLICT`), and quota checks (`429 QUOTA_EXCEEDED`) here.
   - Inject `AsyncSession` and abstract provider interfaces via constructor/parameters.
4. **Dependency Wiring** (`server/app/api/deps.py`):
   - Expose a `Depends()` factory that builds the service with DB session + configured provider (`fake` in local/test).
5. **Router** (`server/app/api/v1/<resource>.py`):
   - Keep the route handler thin: validate inputs, invoke service, return typed response model.
   - NEVER import `app.db` or `app.providers` inside `app/api/v1/`.

## 3. Tests & Hard Verification
1. Add unit/integration tests under `server/tests/` using `fake` providers (and test error paths: 400/401/409/422/429/502).
2. If SSE/WS events are emitted, validate payloads against `../contracts/realtime-events.schema.json` using `jsonschema`.
3. Run all mandatory gates inside `server/`:
   ```bash
   uv run ruff check .
   uv run ruff format --check .
   uv run mypy app
   uv run lint-imports
   uv run pytest
   ```
4. Export updated contract:
   ```bash
   uv run python scripts/export_openapi.py
   ```
5. Review `git diff ../contracts/openapi.json` and notify the Frontend Agent if the contract changed.
