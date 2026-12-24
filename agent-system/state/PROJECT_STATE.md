# Project State

- Product: NEXOR
- Dart package: `universal_document_studio` (kept for import stability; not user-facing)
- Android namespace / applicationId: `com.nexor.universal_document_studio`
- Target: Android
- Primary stack: Flutter/Dart; Kotlin for justified Android integration
- Validated toolchain: Flutter 3.47.8 (stable), Dart 3.13.7, Android SDK 36.0.0 / platform android-37.1, AGP 9.1.0, Gradle 9.3.1, Kotlin 2.4.0
- Current maturity: Foundation validated, CI configured, Material 3 design system and adaptive shell implemented, and pure-Dart storage/file-access contracts implemented; no product features implemented
- App root: `lib/app/app.dart` (`NexorApp`); `lib/main.dart` is a thin bootstrap
- App shell: `lib/app/shell/app_shell.dart` — Material 3 `NavigationBar` on compact widths (< 600px) and `NavigationRail` at 600px+, `AppDestination` enum (Home, Projects, Scanner, Settings), shared `IndexedStack` destination switching, placeholder pages only
- Design system: `lib/design_system/` provides `NexorColors` seed-derived light/dark schemes, `NexorTypography`, `NexorSpacing`, `NexorRadii`, `NexorMotion`, `NexorBreakpoints`, and `NexorTheme` component themes; app root wires `NexorTheme.light()` / `NexorTheme.dark()` with `ThemeMode.system`
- Storage contracts: `lib/core/storage/` provides pure-Dart `FileStore` (streaming binary files), `KeyValueStore` (string key/value), validated relative `StoragePath`, and in-memory test doubles under `core/storage/testing/`; typed errors in `lib/core/errors/storage_exceptions.dart`; no storage package adopted
- Data policy: Local-only initially
- AI policy: Optional BYOK; no AI requirement for core workflows
- UI policy: Google Material 3 / Material Expressive only
- Editor direction: Custom structured editor with full control
- Agent policy: Agent-agnostic, repository-backed state, one authorized task at a time
- Git: branch `main`; commit `bbf2f29` pushed to `origin` (`https://github.com/minkhantthu2692-gif/NEXOR.git`) and verified on remote; APP-002 and STORAGE-001 changes are currently uncommitted
- CI: `.github/workflows/ci.yml` (push/PR to `main` + manual dispatch; Flutter 3.47.8; pub get, format check, analyze, test); remote run result for `bbf2f29` was not verified (GitHub API request timed out)
- Validation: `dart format --output=none --set-exit-if-changed .` passes, `flutter analyze` reports no issues, `flutter test` passes (27 tests). Android build/run on a physical device was not performed (no device connected).

No production document feature is currently claimed as implemented. `lib/features` and `lib/platform` remain empty skeletons. See `docs/ARCHITECTURE.md` for remaining foundation-level gaps.
