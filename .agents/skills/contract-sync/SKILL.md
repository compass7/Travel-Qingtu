---
name: contract-sync
description: >-
  Use this skill whenever FastAPI schemas or routes change, or when the Flutter client needs to
  regenerate Dio and Freezed API code from contracts/openapi.json.
---

# Contract Sync Runbook (FastAPI <-> OpenAPI <-> Flutter)

Keep the Backend Agent (`server/`) and Frontend Agent (`app/`) strictly synchronized through `contracts/openapi.json`.

## Step 1: Backend Export (Backend Agent)
Run inside `server/`:
```bash
uv run python scripts/export_openapi.py
```
Verify:
- `contracts/openapi.json` updated cleanly with deterministic key ordering.
- Inspect `git diff contracts/openapi.json` for accidental breaking changes (removed fields, changed status codes, enum renames).
- If SSE or WebSocket event structures changed, also update `contracts/realtime-events.schema.json` and run backend schema tests.

## Step 2: Frontend Regeneration (Frontend Agent)
Run inside `app/`:
```bash
dart run swagger_parser
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

## Step 3: Conflict / Drift Resolution
- Never hand-edit `app/lib/gen/api/**` to fix a mismatch.
- If a field or status code disagrees with `TECH_SPEC.md`, stop and fix it at the source (`server/app/schemas/` + `server/app/api/v1/`), re-export `contracts/openapi.json`, and re-run Step 2.
