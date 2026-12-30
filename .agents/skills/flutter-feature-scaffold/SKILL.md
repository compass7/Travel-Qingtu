---
name: flutter-feature-scaffold
description: >-
  Use this skill when creating or refactoring a Flutter feature module under app/lib/features/
  (onboarding, trips, assistant, generation) to ensure strict Feature-First Clean Architecture,
  Riverpod codegen, design token usage, and test coverage.
---

# Flutter Feature Scaffold Runbook

Follow these steps whenever adding a new feature or screen under `app/lib/features/<feature>/`.

## 1. Confirm Contract & Architecture First
1. Read `../contracts/openapi.json` (and `../contracts/realtime-events.schema.json` if SSE/WS is involved).
2. Read `app/AGENTS.md` and `TECH_SPEC.md` Section 3.4 for the feature's route and provider names.
3. If `app/lib/gen/api/` is missing required DTOs, run the `contract-sync` skill first. Do NOT hand-write duplicate DTOs.

## 2. Create Feature-First Directory Layout
```text
app/lib/features/<feature>/
├── data/
│   ├── <feature>_repository_impl.dart
│   └── <feature>_mapper.dart
├── domain/
│   ├── <feature>_models.dart       # @freezed pure Dart models
│   └── <feature>_repository.dart   # abstract interface class
└── presentation/
    ├── providers/
    │   └── <feature>_controller.dart # @riverpod class / provider
    ├── screens/
    │   └── <feature>_screen.dart
    └── widgets/
        └── <component>.dart
```

## 3. Implementation Checklist
- [ ] Domain models use `@freezed` and contain zero Flutter/Dio imports.
- [ ] Providers use `@riverpod` codegen (`part '<file>.g.dart';`), never legacy `StateNotifier`.
- [ ] All colors/radii/shadows come from `QtColors` and `Theme.of(context).extension<QtThemeExtension>()!`.
- [ ] Every `AsyncValue` handles loading, error (with retry action), and empty state.
- [ ] All interactive controls include `Semantics` labels and >= 44x44 tap targets.
- [ ] Register routes cleanly in `app/lib/app.dart` (`go_router`).

## 4. Tests & Hard Verification
1. Add unit tests for the `@riverpod` controller using `ProviderContainer` + `mocktail` in `app/test/features/<feature>/`.
2. Add a widget or Golden test (`golden_toolkit`) for key visual states (default, loading, error, empty).
3. Run:
   ```bash
   cd app
   dart run build_runner build --delete-conflicting-outputs
   flutter analyze
   flutter test
   ```
4. Verify zero analyzer warnings and 100% passing tests before reporting completion.
