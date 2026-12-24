# ADR-010: Settings persistence baseline

- Status: Accepted
- Date: 2026-12-24
- Related task: SETTINGS-001

## Decision

- Model app-level preferences as a pure-Dart immutable value object `AppSettings` in `lib/features/settings/domain/`, with `AppThemeMode` (`system`, `light`, `dark`) and defaults: `themeMode: system`, `dynamicColorEnabled: false`, `hapticsEnabled: true`, `animationsEnabled: true`.
- Expose `SettingsRepository` (`load`, `save`) and typed errors (`InvalidSettingsException`, `UnsupportedSettingsSchemaException`) in the domain layer.
- Implement `KeyValueSettingsRepository` in `lib/features/settings/data/` using `KeyValueStore` with a single key (`app.settings`) holding one JSON object with integer `schemaVersion` (`1` currently), string `themeMode`, and boolean toggles.
- Load behavior: absent key returns defaults; within schema version `1`, missing fields fall back to defaults; malformed JSON, non-object payloads, missing/non-integer or unsupported schema versions, unknown theme values, non-boolean toggle values, and explicit nulls raise typed exceptions. Corrupt or unsupported payloads are not overwritten on load.
- Save always writes the current schema version, replacing the prior payload.
- No settings UI, application layer, state management, or third-party package is introduced by this task.

## Rationale

Settings must be typed in domain code and independent of Flutter/Android so the app root and settings UI can consume them later without coupling to storage. JSON under a single key fits `KeyValueStore` without adding a database dependency. Schema versioning plus field-level defaults keeps earlier payloads loadable as fields are added, while typed failures prevent silent reset of user preferences. Defaulting dynamic color off avoids advertising behavior the app cannot yet perform.

## Consequences

- A concrete persistent `KeyValueStore` adapter is still required before settings survive process restarts in production; until then the in-memory double is test-only.
- Adding a settings field requires a default, encoding/decoding support, and tests; incompatible changes require a schema version bump and migration decision.
- Settings UI or app-root wiring will need a mapping from `AppThemeMode` to Flutter's `ThemeMode` and must handle typed load failures explicitly (for example, presenting a recoverable error).
- Secrets (API keys/tokens) must not be added to `AppSettings` or this repository; they belong in a future Keystore-backed secure store.
