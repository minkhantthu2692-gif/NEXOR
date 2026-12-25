# Handoff — DOCUMENT-004

- Status: completed (committed and pushed as `ac396b0` with explicit user authorization)
- Agent/tool: opencode
- Date: 2026-12-25

## Summary

Wired local document persistence and the existing `DocumentLibraryController` into the runtime app and replaced the placeholder Home page with a read-only Material 3 document library.

- `NexorApp` now requires `SettingsRepository` and `DocumentRepository`, owns and disposes both `SettingsController` and `DocumentLibraryController`, and starts both loads in `initState`.
- `lib/main.dart` composes `FileStoreDocumentRepository(FileSystemFileStore())` alongside the existing settings repository.
- Added `DocumentLibraryPage` on the Home destination with loading, typed-error guidance + Retry, empty, sorted document list, and stale-refresh error banner states.
- `AppShell` now passes the controller to Home and replaces the no-op Search action with a working "Refresh documents" action.
- Deleted the obsolete placeholder `HomePage`.
- No create/delete/open UI, reader/editor, import/export, search, AI, cloud sync, new dependency, or platform/Kotlin change was added.

## Files changed

Created:

- `lib/features/documents/presentation/document_library_page.dart`
- `test/features/documents/presentation/document_library_page_test.dart`
- `test/app/app_document_library_test.dart`
- `docs/decisions/ADR-017-document-library-home-wiring.md`
- `agent-system/handoffs/DOCUMENT-004.md`

Modified:

- `lib/app/app.dart`
- `lib/app/shell/app_shell.dart`
- `lib/main.dart`
- `test/widget_test.dart`
- `test/app/app_shell_test.dart`
- `test/design_system/nexor_theme_test.dart`
- `test/features/settings/presentation/settings_page_test.dart`

Deleted:

- `lib/app/shell/home_page.dart`

Documentation/state modified:

- `README.md`
- `docs/ARCHITECTURE.md`
- `docs/ROADMAP.md`
- `docs/TECH_STACK.md`
- `docs/SECURITY.md`
- `docs/DESIGN_SYSTEM.md`
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`

## Decisions

- Keep `main.dart` as the single production composition root and use constructor injection rather than adding a DI framework.
- Let `NexorApp` own and dispose the document library controller, matching the existing settings-controller pattern.
- Keep presentation stateful and feature-owned: `DocumentLibraryPage` subscribes to the controller and handles controller replacement in `didUpdateWidget`.
- Reuse the controller's retained-list behavior by showing a stale-data banner when refresh fails after a successful load.
- Offer only Retry/reload on library failures so the UI never discards stored documents; no destructive reset/delete recovery.
- Remove the placeholder `HomePage` and its dead controls/indeterminate progress indicator.
- Keep the library read-only; `loadDocument`, `create`, `save`, and `delete` remain unexercised by the UI.

## Validation actually run

- `dart format --output=none --set-exit-if-changed .` (Flutter-managed Dart): passed, 0 changed (latest run: 60 files, 0 changed).
- `flutter analyze`: passed, "No issues found!" (latest run).
- `flutter test -r expanded`: passed, 206 tests (194 prior + 8 `DocumentLibraryPage` widget tests + 4 app wiring tests; latest run).
- `flutter build apk --debug --target-platform android-arm64`: passed during implementation in 165.7s, producing `build/app/outputs/flutter-apk/app-debug.apk` (82,639,231 bytes; artifact presence and size re-checked). Not rerun after docs/state-only edits.
- `adb devices -l`: no devices attached. Install/on-device runtime validation not performed.
- `git status --short --branch` and recent log inspected during implementation: `main` was at `0f5784a`, tracking `origin/main`; DOCUMENT-004 changes were then uncommitted. After handoff, the user authorized "commit, push and continue"; DOCUMENT-004 was committed as `ac396b0` and pushed to `origin/main`.

Tests added/changed:

- Added 8 page tests covering loading, empty, ordered list + metadata, provenance labels, typed load error + retry recovery, newer-schema guidance, failed-refresh stale-list banner + retry, and replacement controller handling.
- Added 4 app tests covering startup persistence load on Home, refresh app-bar action reloading from storage, startup load failure + retry recovery, and failed refresh keeping the loaded library with an error banner.
- Updated existing widget/app/theme/settings tests for the new `NexorApp` repository dependency and the Home destination now rendering the document library.

## Known limitations / blockers

- No Android device/emulator attached; debug APK was built but not installed or runtime-validated on-device.
- Remote CI was not verified in this environment.
- As delivered by DOCUMENT-004 (before DOCUMENT-005), the library was read-only; there was no create/delete/open UI, reader/editor, import/export, search, sort controls, pagination, AI, or cloud sync.
- Any corrupt, malformed, or unsupported-schema document fails the whole list load (repository semantics); UI only retries and preserves files.
- Full library/documents remain in memory; no database/index, migrations, payload-size limit, or performance measurement.
- `FileSystemFileStore` is app-private but unencrypted; no managed path convention, backup/restore, quota, cache eviction, or SAF import/export.
- AppBar refresh remains enabled during loading; the controller ignores requests during mutations and discards stale results via generation tokens.
- DOCUMENT-004 changes were committed and pushed as `ac396b0` with separate user authorization; the subsequent DOCUMENT-005 work was later committed and pushed as `4cb9f94`.

## Documentation and state updated

- Added ADR-017.
- Updated README and architecture/design-system/roadmap/tech-stack/security docs.
- Updated all `agent-system/state/` files: `DOCUMENT-004` completed; no task authorized/in progress; `DOCUMENT-003` recorded as pushed at `0f5784a`; `DOCUMENT-004` recorded as uncommitted/unpushed; validation and blocker records refreshed; next action is suggestion-only.

## Remaining work within this task

None. Implementation, validation, docs, state, and handoff are complete.

## Suggested next task (not authorized)

`DOCUMENT-005` — Add a minimal local document creation flow from the Home library (Material 3 action, title prompt, `DocumentLibraryController.create`, then visible library refresh); no import/export, delete, reader/editor, AI, or cloud sync.

**Required final state: STOPPED — waiting for user instruction.**
