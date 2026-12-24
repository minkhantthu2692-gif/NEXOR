# Project State

- Product: NEXOR
- Dart package: `universal_document_studio` (kept for import stability; not user-facing)
- Android namespace / applicationId: `com.nexor.universal_document_studio`
- Target: Android
- Primary stack: Flutter/Dart; Kotlin for justified Android integration
- Validated toolchain: Flutter 3.47.8 (stable), Dart 3.13.7, Android SDK 36.0.0 / platform android-37.1, AGP 9.1.0, Gradle 9.3.1, Kotlin 2.4.0
- Current maturity: Foundation validated, CI configured, Material 3 design system and adaptive shell implemented, storage/file-access contracts, typed settings repository, persistent preferences-backed key/value adapter, and settings controller + Material 3 Settings screen wired into the app root (theme mode persisted/applied; explicit loading/error/reset states); no document workflows, persistent document/file adapters, or device-validated build yet
- App root: `lib/app/app.dart` (`NexorApp` StatefulWidget; requires `SettingsRepository`, owns/disposes `SettingsController`, loads settings in `initState`, maps `AppThemeMode` to `MaterialApp.themeMode`); `lib/main.dart` composes `KeyValueSettingsRepository(SharedPreferencesKeyValueStore())`
- App shell: `lib/app/shell/app_shell.dart` — Material 3 `NavigationBar` on compact widths (< 600px) and `NavigationRail` at 600px+, `AppDestination` enum (Home, Projects, Scanner, Settings), shared `IndexedStack` destination switching; Settings destination renders `SettingsPage`, Home/Projects/Scanner remain placeholder/basic pages
- Design system: `lib/design_system/` provides `NexorColors` seed-derived light/dark schemes, `NexorTypography`, `NexorSpacing`, `NexorRadii`, `NexorMotion`, `NexorBreakpoints`, and `NexorTheme` component themes; app root wires `NexorTheme.light()` / `NexorTheme.dark()` with theme mode from persisted settings
- Storage contracts: `lib/core/storage/` provides pure-Dart `FileStore` (streaming binary files), `KeyValueStore` (string key/value), validated relative `StoragePath`, and in-memory test doubles under `core/storage/testing/`; typed errors in `lib/core/errors/storage_exceptions.dart`
- Persistent key/value adapter: `lib/platform/storage/shared_preferences_key_value_store.dart` (`SharedPreferencesKeyValueStore`) implements `KeyValueStore` over `SharedPreferencesAsync` from `shared_preferences ^2.5.6` (Android DataStore-backed via `shared_preferences_android 2.5.5`); lazily creates `SharedPreferencesAsync` on first use; `clear` uses an allow-list of visible keys. Dev dependency `shared_preferences_platform_interface ^2.4.2` for test fake. Wired into runtime through `lib/main.dart`.
- Settings feature: `lib/features/settings/`
  - `domain/`: `AppSettings` (`themeMode`, `dynamicColorEnabled`, `hapticsEnabled`, `animationsEnabled`), `AppThemeMode`, `SettingsRepository`, typed exceptions (`InvalidSettingsException`, `UnsupportedSettingsSchemaException`, `SettingsOperationException`).
  - `data/`: `KeyValueSettingsRepository` storing schema-versioned JSON (version 1) under key `app.settings` in a `KeyValueStore`.
  - `application/`: pure-Dart `SettingsController` (loading/ready/error status, listeners, optimistic save with revert, explicit reset-to-defaults recovery, unexpected failures wrapped as `SettingsOperationException`).
  - `presentation/`: Material 3 `SettingsPage` — loading/error/reset states; Appearance with System/Light/Dark theme selector and disabled value-false Dynamic color placeholder; Feedback & motion switches for Haptics and Animations; save failure banner. Theme mode is applied globally; haptics/animations preferences are persisted but not yet enforced globally; dynamic color is not implemented.
- Admitted runtime dependencies: Flutter SDK, `shared_preferences ^2.5.6` (ADR-011). Dev dependencies: `flutter_test`, `flutter_lints ^5.0.0`, `shared_preferences_platform_interface ^2.4.2`. No state-management/DI/routing package.
- Data policy: Local-only initially
- AI policy: Optional BYOK; no AI requirement for core workflows
- UI policy: Google Material 3 / Material Expressive only
- Editor direction: Custom structured editor with full control
- Agent policy: Agent-agnostic, repository-backed state, one authorized task at a time
- Git: branch `main`; commits `bbf2f29` (foundation/theme/shell), `4c7c9de` (APP-002 + STORAGE-001), `d72d6d5` (SETTINGS-001), and `3884bc5` (STORAGE-002) pushed to `origin` (`https://github.com/minkhantthu2692-gif/NEXOR.git`) and verified; SETTINGS-002 changes are currently uncommitted
- CI: `.github/workflows/ci.yml` (push/PR to `main` + manual dispatch; Flutter 3.47.8; pub get, format check, analyze, test); remote run status for recent commits was not verified (GitHub API requests timed out earlier)
- Validation: `dart format --output=none --set-exit-if-changed .` passes, `flutter analyze` reports no issues, `flutter test` passes (72 tests). `flutter build apk --debug` did not complete within 900s during Gradle `assembleDebug` in an earlier attempt; no APK was produced and on-device/runtime persistence was not validated.

No production document feature is currently claimed as implemented. Settings domain/data/application/presentation slices exist; document features and persistent document/file adapters do not. See `docs/ARCHITECTURE.md` for remaining foundation-level gaps.
