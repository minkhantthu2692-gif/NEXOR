# Project State

- Product: NEXOR
- Dart package: `universal_document_studio` (kept for import stability; not user-facing)
- Android namespace / applicationId: `com.nexor.universal_document_studio`
- Target: Android
- Primary stack: Flutter/Dart; Kotlin for justified Android integration
- Validated toolchain: Flutter 3.47.8 (stable), Dart 3.13.7, Android SDK 36.0.0 / platform android-37.1, AGP 9.1.0, Gradle 9.3.1, Kotlin 2.4.0
- Current maturity: Foundation validated, CI configured, Material 3 design system and adaptive shell implemented, storage/file-access contracts, typed settings repository, and a persistent `shared_preferences`-backed `KeyValueStore` adapter implemented; no settings UI, app-root wiring, or persistent document storage yet
- App root: `lib/app/app.dart` (`NexorApp`); `lib/main.dart` is a thin bootstrap
- App shell: `lib/app/shell/app_shell.dart` — Material 3 `NavigationBar` on compact widths (< 600px) and `NavigationRail` at 600px+, `AppDestination` enum (Home, Projects, Scanner, Settings), shared `IndexedStack` destination switching, placeholder pages only; not yet wired to persisted settings
- Design system: `lib/design_system/` provides `NexorColors` seed-derived light/dark schemes, `NexorTypography`, `NexorSpacing`, `NexorRadii`, `NexorMotion`, `NexorBreakpoints`, and `NexorTheme` component themes; app root wires `NexorTheme.light()` / `NexorTheme.dark()` with `ThemeMode.system`
- Storage contracts: `lib/core/storage/` provides pure-Dart `FileStore` (streaming binary files), `KeyValueStore` (string key/value), validated relative `StoragePath`, and in-memory test doubles under `core/storage/testing/`; typed errors in `lib/core/errors/storage_exceptions.dart`
- Persistent key/value adapter: `lib/platform/storage/shared_preferences_key_value_store.dart` (`SharedPreferencesKeyValueStore`) implements `KeyValueStore` over `SharedPreferencesAsync` from `shared_preferences ^2.5.6` (Android DataStore-backed via `shared_preferences_android 2.5.5`); `clear` uses an allow-list of visible keys. Dev dependency `shared_preferences_platform_interface ^2.4.2` for test fake. Adapter is not yet constructed by the app root.
- Settings feature: `lib/features/settings/domain/` provides `AppSettings` (`themeMode`, `dynamicColorEnabled`, `hapticsEnabled`, `animationsEnabled`), `AppThemeMode`, `SettingsRepository`, and typed exceptions; `lib/features/settings/data/key_value_settings_repository.dart` stores schema-versioned JSON (version 1) under key `app.settings` in a `KeyValueStore`, with defaults for missing data and typed errors for corrupt/unsupported payloads. No settings UI, application layer, or runtime wiring yet.
- Admitted runtime dependencies: Flutter SDK, `shared_preferences ^2.5.6` (ADR-011). Dev dependencies: `flutter_test`, `flutter_lints ^5.0.0`, `shared_preferences_platform_interface ^2.4.2`.
- Data policy: Local-only initially
- AI policy: Optional BYOK; no AI requirement for core workflows
- UI policy: Google Material 3 / Material Expressive only
- Editor direction: Custom structured editor with full control
- Agent policy: Agent-agnostic, repository-backed state, one authorized task at a time
- Git: branch `main`; commits `bbf2f29` (foundation/theme/shell), `4c7c9de` (APP-002 + STORAGE-001), and `d72d6d5` (SETTINGS-001) pushed to `origin` (`https://github.com/minkhantthu2692-gif/NEXOR.git`) and verified; STORAGE-002 changes are currently uncommitted
- CI: `.github/workflows/ci.yml` (push/PR to `main` + manual dispatch; Flutter 3.47.8; pub get, format check, analyze, test); remote run status for recent commits was not verified (GitHub API requests timed out earlier)
- Validation: `dart format --output=none --set-exit-if-changed .` passes, `flutter analyze` reports no issues, `flutter test` passes (53 tests). `flutter build apk --debug` was attempted but did not complete within 900s during Gradle `assembleDebug`; no APK was produced. On-device persistence was not validated.

No production document feature is currently claimed as implemented. Only the settings feature has domain/data slices; no settings UI exists. See `docs/ARCHITECTURE.md` for remaining foundation-level gaps.
