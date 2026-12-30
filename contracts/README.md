# API & Realtime Contracts

This directory is the **Single Source of Truth** bridging the Backend Agent (`server/`) and Frontend Agent (`app/`).

## Files

| File | Scope | Generator / Owner | Consumer |
| :--- | :--- | :--- | :--- |
| `openapi.json` | All `/v1` REST endpoints, DTOs, error envelopes, headers | Backend Agent (`server/scripts/export_openapi.py`) | Frontend Agent (`app/swagger_parser.yaml` -> `app/lib/gen/api/`) |
| `realtime-events.schema.json` | SSE (`/v1/jobs/{id}/events`) and WebSocket ASR (`/v1/asr/stream`) payloads | Shared contract (Architect / Backend) | Both Backend serializers & Frontend parsers (validated in unit tests) |

## Contract-First Workflow

1. **Baseline**: `openapi.json` starts as a baseline derived from `TECH_SPEC.md` Section 9 (`x-status: baseline-from-tech-spec`).
2. **Backend Updates**: Once `server/app/main.py` exists, the Backend Agent updates Pydantic v2 schemas and FastAPI routes, then runs:
   ```bash
   cd server && uv run python scripts/export_openapi.py
   ```
   This overwrites `contracts/openapi.json` deterministically with sorted keys.
3. **Frontend Regeneration**: Whenever `contracts/openapi.json` changes, the Frontend Agent runs:
   ```bash
   cd app
   dart run swagger_parser
   dart run build_runner build --delete-conflicting-outputs
   ```
4. **No Hand-Edited Generated Code**:
   - Never manually edit `app/lib/gen/api/**`.
   - Never manually edit `contracts/openapi.json` once `server/app/main.py` is bootstrapped (always change the FastAPI Pydantic schema and re-export).

## Breaking Change Protocol

If a backend change removes/renames a field, alters an enum value, or changes a status code:
1. Document the delta clearly in the handoff message (referencing `contracts/openapi.json` diff).
2. Notify the Frontend Agent to regenerate clients and run `flutter analyze` + `flutter test` before merging.
