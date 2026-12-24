# Project State

- Product: NEXOR
- Dart package: `universal_document_studio` (kept for import stability; not user-facing)
- Android namespace / applicationId: `com.nexor.universal_document_studio`
- Target: Android
- Primary stack: Flutter/Dart; Kotlin for justified Android integration
- Validated toolchain: Flutter 3.47.8 (stable), Dart 3.13.7, Android SDK 36.0.0 / platform android-37.1, AGP 9.1.0, Gradle 9.3.1, Kotlin 2.4.0
- Current maturity: Foundation validated, CI configured, Material 3 design system and adaptive shell implemented, storage/file-access contracts and typed settings repository implemented; no product UI or persistent adapter implemented
- App root: `lib/app/app.dart` (`NexorApp`); `lib/main.dart` is a thin bootstrap
- App shell: `lib/app/shell/app_shell.dart` — Material 3 `NavigationBar` on compact widths (< 600px) and `NavigationRail` at 600px+, `AppDestination` enum (Home, Projects, Scanner, Settings), shared `IndexedStack` destination switching, placeholder pages only; not yet wired to persisted settings
- Design system: `lib/design_system/` provides `NexorColors` seed-derived light/dark schemes, `NexorTypography`, `NexorSpacing`, `NexorRadii`, `NexorMotion`, `NexorBreakpoints`, and `NexorTheme` component themes; app root wires `NexorTheme.light()` / `NexorTheme.dark()` with `ThemeMode.system`
- Storage contracts: `lib/core/storage/` provides pure-Dart `FileStore` (streaming binary files), `KeyValueStore` (string key/value), validated relative `StoragePath`, and in-memory test doubles under `core/storage/testing/`; typed errors in `lib/core/errors/storage_exceptions.dart`; no storage package adopted
- Settings feature: `lib/features/settings/domain/` provides `AppSettings` (`themeMode`, `dynamicColorEnabled`, `hapticsEnabled`, `animationsEnabled`), `AppThemeMode`, `SettingsRepository`, and typed exceptions; `lib/features/settings/data/key_value_settings_repository.dart` stores schema-versioned JSON (version 1) under key `app.settings` in a `KeyValueStore`, with defaults for missing data and typed errors for corrupt/unsupported payloads. No settings UI, application layer, or concrete persistent key/value adapter yet.
- Data policy: Local-only initially
- AI policy: Optional BYOK; no AI requirement for core workflows
- UI policy: Google Material 3 / Material Expressive only
- Editor direction: Custom structured editor with full control
- Agent policy: Agent-agnostic, repository-backed state, one authorized task at a time
- Git: branch `main`; commits `bbf2f29` (foundation/theme/shell) and `4c7c9de` (APP-002 + STORAGE-001) pushed to `origin` (`https://github.com/minkhantthu2692-gif/NEXOR.git`) and verified; SETTINGS-001 changes are currently uncommitted
- CI: `.github/workflows/ci.yml` (push/PR to `main` + manual dispatch; Flutter 3.47.8; pub get, format check, analyze, test); remote run status for recent commits was not verified (GitHub API requests timed out earlier)
- Validation: `dart format --output=none --set-exit-if-changed .` passes, `flutter analyze` reports no issues, `flutter test` passes (44 tests). Android build/run on a physical device was not performed (no device connected).

No production document feature is currently claimed as implemented. Only the settings feature has domain/data slices; `lib/platform` remains an empty skeleton. See `docs/ARCHITECTURE.md` for remaining foundation-level gaps.
