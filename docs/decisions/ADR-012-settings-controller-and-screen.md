# ADR-012: Settings controller, runtime wiring, and Material 3 Settings screen

- Status: Accepted; Dynamic color placeholder superseded by ADR-042
- Date: 2026-12-24
- Related task: SETTINGS-002 (dynamic color implemented by THEME-002; ADR-042)

## Decision

- Add a pure-Dart `SettingsController` in `lib/features/settings/application/` (no Flutter/widget/platform imports) with explicit `SettingsStatus` (`loading`, `ready`, `error`), listener registration, typed `loadError`/`saveError`, and an `isSaving` guard.
- `load()` runs on startup; repository `SettingsException`s are stored in `loadError` and leave status `error`; unexpected failures are wrapped as the new typed `SettingsOperationException`.
- Setting updates save optimistically, revert the previous value on failure, clear/record `saveError`, and execute one save at a time. `resetToDefaults()` is the explicit recovery path that persists defaults and returns to `ready`.
- `NexorApp` becomes a `StatefulWidget` requiring a `SettingsRepository`. It creates and disposes the controller, starts `load()` in `initState`, listens for changes, maps persisted `AppThemeMode` to Flutter `ThemeMode`, and passes the controller to `AppShell`.
- `lib/main.dart` composes `KeyValueSettingsRepository(SharedPreferencesKeyValueStore())` and passes it to `NexorApp`; this is the only production composition point. The preferences adapter's `SharedPreferencesAsync` is created lazily on first use.
- Replace the Settings placeholder in `AppShell` with the Material 3 `SettingsPage`:
  - loading indicator while initial load is pending;
  - explicit load-error card with typed-error-specific guidance plus Retry and Reset to defaults actions (reset overwrites damaged/newer stored payloads only when the user invokes it);
  - ready view with Appearance (System/Light/Dark `SegmentedButton`) and Feedback & motion switches (Haptic feedback, Animations);
  - Dynamic color was originally a disabled, value-false switch marked "Not yet available"; THEME-002/ADR-042 now enables it only when an Android 12+ palette source is available and applies the persisted preference at the app root;
  - save failures display an inline error banner and the reverted value.
- Theme mode is applied globally through `MaterialApp.themeMode`. Haptic and animation preferences are persisted only; they are not yet enforced by platform feedback or animation behavior.

## Rationale

Settings are the first feature that needs runtime state, persistence, and UI. A small pure-Dart controller with injected repository avoids admitting a state-management or DI package before requirements justify one, while keeping domain/application logic testable without Flutter. Making `NexorApp` own the controller lifecycle gives deterministic startup loading and disposal. Failing explicitly with typed errors and an intentional reset action avoids silently discarding newer or corrupt stored settings. Disabling dynamic color keeps UI claims honest until wallpaper-color support exists.

## Consequences

- `NexorApp` requires a `SettingsRepository`; tests and future callers must provide one (in-memory repository for widget tests). General app-wide state management, DI, routing, and error-reporting conventions remain open.
- `SettingsOperationException` was added to `lib/features/settings/domain/settings_exceptions.dart` so unexpected adapter failures still surface as typed settings errors.
- Settings load/save errors are visible in the Settings screen; startup does not block the rest of the app while settings are loading or failed, and defaults remain active until a successful load/reset.
- Reset to defaults after an unsupported future schema overwrites that newer payload only through explicit user action.
- Existing HomePage contains an indeterminate `LinearProgressIndicator`; widget tests that keep HomePage alive in the `IndexedStack` cannot use `pumpAndSettle` and must use bounded pumps. SETTINGS-002 tests follow that pattern.
- Applying haptic and animation preferences app-wide remains future work. Dynamic color support is now delivered by ADR-042; platform-runtime verification still depends on an unlocked Android device. The Settings theme selector was also made full-width and viewport-responsive by ADR-042.
