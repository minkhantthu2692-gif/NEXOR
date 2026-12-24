# Current Phase

Phase 0 — Repository and Flutter foundation: complete (`FOUNDATION-001`, `FOUNDATION-002`).
Phase 1 — App shell, design tokens, Material theme foundation: core delivered (`THEME-001`, `APP-001`, `APP-002`).
Phase 2 — Local storage, file access, settings persistence, backup foundations: in progress (`STORAGE-001`, `SETTINGS-001`, `STORAGE-002`, `SETTINGS-002`, `STORAGE-003`).

Status: storage/file-access contracts and in-memory doubles (`STORAGE-001`), typed settings repository (`SETTINGS-001`), persistent `SharedPreferencesKeyValueStore` adapter and dependency admission (`STORAGE-002`), pure-Dart `SettingsController` + Material 3 `SettingsPage` + `NexorApp` wiring (`SETTINGS-002`), and persistent app-private `FileSystemFileStore` adapter with dependency admission (`STORAGE-003`; ADR-013). Settings load at startup, apply persisted theme mode globally, persist changes to the preferences-backed store, and expose explicit loading/error/reset/save-failure UI. `FileSystemFileStore` streams reads, stages writes under `<root>/.nexor-tmp/` for atomic replacement, and has 12 dart:io tests, but is not yet consumed by any feature. Dynamic color is a disabled placeholder; haptics/animations preferences are saved but not yet enforced globally. No document database adapter, Storage Access Framework import/export, backup/restore, general state-management/DI package, or device-validated APK exists. No task is currently in progress.

STORAGE-003 changes are uncommitted. All further work must be explicitly authorized by the user.
