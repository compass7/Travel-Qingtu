---
description: Global monorepo charter and multi-agent engineering constraints for QingTu (晴途).
---

# QingTu (晴途) · Global Multi-Agent Charter

> **Source of Truth**: [PRD.md](./PRD.md) · [TECH_SPEC.md](./TECH_SPEC.md) · [CONSTRAINTS_REGISTRY.md](./CONSTRAINTS_REGISTRY.md)

## 1. Monorepo Ownership & Agent Boundaries

This repository uses a strict multi-agent split so Frontend and Backend agents can work in parallel without drift or merge conflicts.

| Directory | Owner Role | Allowed Writers | Read Access |
| :--- | :--- | :--- | :--- |
| `app/` | Frontend Agent (Flutter) | Frontend Agent | All agents |
| `server/` | Backend Agent (FastAPI) | Backend Agent | All agents |
| `contracts/openapi.json` | Backend Agent (generated) | Backend Agent only (via `export_openapi.py`) | Frontend Agent (read-only) |
| `contracts/realtime-events.schema.json` | Shared Contract | Architect / Backend Agent (must notify Frontend) | All agents |
| `PRD.md`, `TECH_SPEC.md`, `AGENTS.md` | Architect / User | Explicit user approval only | All agents |
| `index.html`, `styles.css`, `data.js`, `app.js`, `logo-bird.svg` | Visual Reference Prototype | Read-only reference (do not break) | All agents |

### Strict Ownership Rule
- **Frontend Agent** MUST NOT modify files under `server/` or hand-edit `contracts/openapi.json`.
- **Backend Agent** MUST NOT modify files under `app/`.
- **Contract-First Handoff**: When any `/v1` REST endpoint, schema, or error code changes, the Backend Agent updates `server/`, runs `server/scripts/export_openapi.py` to refresh `contracts/openapi.json`, and hands off the diff. The Frontend Agent then runs `swagger_parser` + `build_runner` to regenerate Dart models and Dio clients.

## 2. Shared Engineering Contracts (Non-Negotiable)

1. **API Prefix & Envelope**:
   - All HTTP routes use prefix `/v1` (except `/healthz` and `/readyz` if mounted at root or `/v1`; match `contracts/openapi.json`).
   - All error responses MUST follow:
     ```json
     {"error": {"code": "UPPER_SNAKE_CASE", "message": "Human-readable Chinese message"}}
     ```
   - Standard error codes: `QUOTA_EXCEEDED` (429), `INTENT_INCOMPLETE` (422), `VERSION_CONFLICT` (409), `LLM_TIMEOUT` (502), `LLM_INVALID_OUTPUT` (502), `ASR_UNAVAILABLE` (503), `CONTENT_BLOCKED` (400).
2. **Concurrency & Idempotency**:
   - `POST /v1/trips/generate` MUST require `Idempotency-Key` header.
   - Trip/node mutation endpoints MUST validate optimistic version via `If-Match` (or `base_version`) and return `409 VERSION_CONFLICT` on mismatch.
3. **Security & Privacy**:
   - Zero third-party API keys (LLM, ASR, AMap) in `app/` or committed to Git. All third-party calls happen in `server/app/providers/`.
   - Voice audio is NEVER persisted to disk or database; stream in memory only.
   - Logs MUST redact tokens and raw user transcripts.
4. **Currency & Units**:
   - All monetary values (`budget`, `cost`, `total_cost`) are integer CNY yuan (`int`), never floating-point.
   - IDs are UUID v4 strings; timestamps are ISO-8601 UTC (`timestamptz`).

## 3. Global Negative Constraints ("Never" List)

Every agent MUST obey these bans:
- **NEVER** add lint/type suppressions (`# noqa`, `# type: ignore`, `// ignore:`, `// ignore_for_file:`) without an explicit inline justification explaining why no clean fix exists.
- **NEVER** leave production stubs (`TODO: implement`, `NotImplementedError`, `UnimplementedError`, empty `catch` blocks) in completed tasks.
- **NEVER** delete, weaken, or skip existing tests to make a check pass.
- **NEVER** add unapproved third-party packages outside `TECH_SPEC.md` / `CONSTRAINTS_REGISTRY.md` without asking the user first.
- **NEVER** invent undocumented API fields or silently diverge from `contracts/openapi.json` and `contracts/realtime-events.schema.json`.

## 4. Definition of Done (Mandatory Quality Gates)

Before reporting any task complete, the owning agent MUST run and pass all gates for its side:

- **Backend (`server/`)**:
  1. `uv run ruff check .` and `uv run ruff format --check .`
  2. `uv run mypy app`
  3. `uv run lint-imports`
  4. `uv run pytest`
  5. If API changed: `uv run python scripts/export_openapi.py` and verify `git diff contracts/openapi.json`
- **Frontend (`app/`)**:
  1. If contracts changed: `dart run swagger_parser` + `dart run build_runner build --delete-conflicting-outputs`
  2. `flutter analyze` (zero warnings/errors)
  3. `flutter test`

## 5. Sub-Directory Rules & Project Skills

- Frontend rules: [app/AGENTS.md](./app/AGENTS.md)
- Backend rules: [server/AGENTS.md](./server/AGENTS.md)
- Contract workflow: [contracts/README.md](./contracts/README.md)
- Reusable skills (`.agents/skills/`):
  - `contract-sync`: Export OpenAPI from FastAPI and regenerate Flutter Dio/Freezed client.
  - `flutter-feature-scaffold`: Create a Feature-First Flutter module with Riverpod codegen and tests.
  - `fastapi-endpoint-scaffold`: Create a layered FastAPI endpoint with `import-linter` compliance and tests.
