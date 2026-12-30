---
description: Frontend Agent constraints for QingTu Flutter app (Feature-First, Riverpod codegen, Dio, Freezed, GoRouter).
---

# QingTu Frontend Agent Rules (`app/`)

> Inherits global rules from [../AGENTS.md](../AGENTS.md). Architecture source: [../TECH_SPEC.md](../TECH_SPEC.md) Section 3.

## 1. Locked Tech Stack

Do NOT substitute or introduce alternative state management, routing, or networking packages without explicit user approval:
- **SDK**: Flutter 3.x stable / Dart 3 (use sealed classes, pattern matching, records).
- **State Management**: `flutter_riverpod` + `riverpod_annotation` + `riverpod_generator` + `riverpod_lint`.
- **Routing**: `go_router` (declarative routes: `/welcome`, `/`, `/assistant/chat`, `/assistant/voice`, `/assistant/confirm`, `/generate/:jobId`, `/trips/:id`, `/trips/:id/overview`).
- **Networking**: `dio` (single configured client with auth/refresh/retry/error interceptors) + generated API client from `../contracts/openapi.json` via `swagger_parser`.
- **Realtime**:
  - SSE: custom `SseClient` over `dio` (`ResponseType.stream`) with `Last-Event-ID` + `GET /v1/jobs/{id}` gap-fill on reconnect.
  - WebSocket: `web_socket_channel` for `/v1/asr/stream` (PCM 16kHz/16bit/mono from `record`).
- **Models**: `freezed` + `json_serializable` (immutable value objects & union states).
- **Storage & Permissions**: `flutter_secure_storage` (refresh token), `permission_handler` (microphone).
- **UI & Assets**: `flutter_svg` (`logo-bird.svg`), `flutter_animate`, system fonts only (no bundled custom fonts in MVP).
- **Testing**: `flutter_test`, `mocktail`, `golden_toolkit`, `integration_test`.

## 2. Feature-First Architecture & Layer Boundaries

Follow the exact directory structure:
```text
app/lib/
├── main.dart
├── app.dart
├── core/
│   ├── theme/          # QtColors, ThemeData, ThemeExtension (semantic colors, radii, shadows)
│   ├── network/        # Dio factory, interceptors, SseClient, AsrWsClient, AppError mapping
│   ├── storage/        # SecureStorage, lightweight preferences
│   ├── widgets/        # Shared design-system components (buttons, cards, tags, bottom sheets)
│   └── utils/
├── features/
│   ├── onboarding/     # 01 Welcome
│   ├── trips/          # 02 Home + 07 Detail + 08 Route/Budget Overview
│   │   ├── data/       # Repository implementations, remote data sources, DTO->Entity mappers
│   │   ├── domain/     # Pure Dart entities, repository interfaces, business rules
│   │   └── presentation/ # @riverpod controllers/providers, screens, private widgets
│   ├── assistant/      # 03 Text Chat + 04 Voice + 05 Confirm
│   └── generation/     # 06 Generating (SSE-driven)
└── gen/                # Auto-generated code ONLY (swagger_parser, etc.) — NEVER hand-edit
```

### Hard Dependency Rules
- `presentation/` MUST NOT call `Dio` directly or import `data/` implementations; depend on `domain/` models and `@riverpod` providers.
- `domain/` MUST remain pure Dart (no Flutter `material.dart`/`widgets.dart` imports, no `dio` imports).
- `core/` MUST NOT import from `features/`.
- Cross-feature communication goes through shared `domain/` providers (e.g., `draftIntentProvider` shared by chat/voice/confirm) or `go_router` navigation.

## 3. Riverpod & Dart 3 Coding Constraints

1. **Codegen Only**: Always write `@riverpod` annotated functions/classes (`Notifier` / `AsyncNotifier`). NEVER use legacy `StateNotifier`, `StateNotifierProvider`, or `ChangeNotifier`.
2. **Async Safety**:
   - Never use `ref.read` inside `build()` for reactive values (use `ref.watch`).
   - Guard state mutations or `BuildContext` usage after `await` (`ref.mounted` / `context.mounted`).
   - Handle `AsyncValue` exhaustively with Dart 3 `switch` expressions or `.when(...)` — always render loading, error (with retry), and empty states.
3. **Immutability & Widget Hygiene**:
   - Prefer `const` constructors everywhere possible.
   - Keep `build()` concise: decompose complex UI sections into small `StatelessWidget` / `ConsumerWidget` classes rather than helper methods returning `Widget`.
   - Use `QtColors` and `Theme.of(context).extension<QtThemeExtension>()!` — NEVER hardcode raw hex colors inside feature screens.
4. **Optimistic Updates & Concurrency**:
   - Node edits/reorders on `07 Detail` update local provider state optimistically, send `If-Match: <trip.version>`, rollback with a clear snackbar on failure, and refresh from server on `409 VERSION_CONFLICT`.
5. **Accessibility & System Scaling**:
   - Every tappable control MUST have `Semantics` labels/hints and minimum 44x44 logical pixel tap target.
   - Layouts MUST survive system text scaling without overflow (`Flexible` / `Expanded` / `SingleChildScrollView`).

## 4. Visual Reference & Design Tokens

- Match the glacier light-blue visual language in `../index.html` and `../styles.css` (`primary: #38A3F1`, `canvas: #F5FAFE`, `ink: #152C42`, `inkSub: #5B748B`, `tint100: #E2F2FE`).
- Reuse sample trips from `../data.js` as test fixtures and Golden test baselines.
- Route overview (`08`) uses `CustomPainter` with normalized coordinates (or index-based fallback layout when coordinates are null) — NO native map SDK in MVP.

## 5. Frontend "Never" List

- **NEVER** edit files under `server/` or `lib/gen/`.
- **NEVER** put third-party API keys (LLM, ASR, AMap) in Dart code, `.env`, or assets.
- **NEVER** store audio files to disk; stream PCM chunks in memory directly to `/v1/asr/stream` and enforce the 60s max recording cap.
- **NEVER** swallow API errors silently; map `ErrorEnvelope.error.code` (`QUOTA_EXCEEDED`, `ASR_UNAVAILABLE`, `VERSION_CONFLICT`, etc.) to the exact UX behavior specified in `TECH_SPEC.md` Section 9.3.

## 6. Mandatory Verification Commands

Run all commands inside `app/` before marking any frontend task complete:
```bash
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```
When `../contracts/openapi.json` has changed, run `dart run swagger_parser` before `build_runner` (see `.agents/skills/contract-sync/SKILL.md`).
