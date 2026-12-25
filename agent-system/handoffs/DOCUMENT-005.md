# Handoff — DOCUMENT-005

- Status: completed (committed and pushed as `4cb9f94` with explicit user authorization)
- Agent/tool: opencode
- Date: 2026-12-25

## Summary

Added minimal local document creation from the Home library while leaving all other document workflows out of scope.

- Added pure-Dart `NewDocumentFactory` in `lib/features/documents/application/new_document_factory.dart`: trims the title, rejects blank input with `InvalidDocumentException`, normalizes the clock to UTC, creates `created` provenance with no authors/pages, one empty `section-1`, and a unique `doc-<base36 UTC microseconds>-<32 hex chars>` ID from `Random.secure()` (optional clock/ID generator for tests).
- Added Material 3 `NewDocumentDialog` / `showNewDocumentDialog` in `lib/features/documents/presentation/new_document_dialog.dart`: autofocus "Title" field, "Enter a title" validation, Cancel, and Create returning the trimmed title.
- Updated `DocumentLibraryPage` with an optional injected `NewDocumentFactory`, a Material 3 extended FAB "New document" visible only when `ready` (empty and populated lists), disabled/"Creating…" while `isMutating`, and hidden when loading or showing an error/stale-refresh state.
- Confirming the dialog builds the document, calls `DocumentLibraryController.create`, relies on the controller's post-success upsert/notify to update the visible list (no extra `refresh()`), shows a success SnackBar `Created "<title>"`, and shows typed, non-destructive SnackBar guidance on failure while preserving the library. Increased list/empty bottom padding for the FAB.
- No new dependency, schema/codec/repository change, route, platform/Kotlin change, open/delete/reader/editor/import/export UI, or AI/cloud work was added.
- `DOCUMENT-004` was committed and pushed as `ac396b0` with explicit user authorization before this task began. After handoff, the user authorized "committ, push and continue"; `DOCUMENT-005` was committed as `4cb9f94` and pushed to `origin/main`, and work continued with `DOCUMENT-006`.

## Files changed

Created:

- `lib/features/documents/application/new_document_factory.dart`
- `lib/features/documents/presentation/new_document_dialog.dart`
- `test/features/documents/application/new_document_factory_test.dart`
- `docs/decisions/ADR-018-document-creation-flow.md`
- `agent-system/handoffs/DOCUMENT-005.md`

Modified:

- `lib/features/documents/presentation/document_library_page.dart`
- `test/features/documents/presentation/document_library_page_test.dart`
- `test/app/app_document_library_test.dart`
- `agent-system/handoffs/DOCUMENT-004.md` (post-commit/push status correction)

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

- Keep document construction in a pure-Dart application-layer factory so model invariants (trimmed non-blank title, UTC timestamps, created provenance, empty initial section, bounded generated ID) are unit-testable without widgets.
- Generate local IDs without adding a UUID dependency; `Random.secure()` plus UTC microseconds yields unique IDs comfortably below the repository's 120-byte limit and avoids modifying repository contracts.
- Collect only a title in a Material 3 `AlertDialog`; the new document intentionally starts with an empty section rather than inventing editor behavior.
- Rely on `DocumentLibraryController.create`'s existing post-success upsert and listener notification instead of issuing a second `refresh()`, which could fail after a successful write.
- Show the FAB only when the library is `ready` because the controller refuses mutations in loading/error states; disable it while `isMutating` to prevent concurrent mutations.
- Keep failure handling non-destructive: typed SnackBar guidance, no delete/reset action, and the existing library remains visible. `operationError` remains available on the controller until the next operation.
- Allow test injection of clock/ID generator into `NewDocumentFactory` and an optional factory into `DocumentLibraryPage`; production uses defaults.

## Validation actually run

- `dart format --output=none --set-exit-if-changed .` (Flutter-managed Dart): passed, 63 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r expanded`: passed, 215 tests (206 prior + 9 new: 4 factory unit tests + 4 page creation widget tests + 1 app integration test).
- `flutter build apk --debug --target-platform android-arm64`: passed in 15.3s, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,424,587 bytes).
- `adb devices -l`: no devices attached; install/on-device runtime validation not performed.
- Git: during implementation `main` was at `ac396b0` tracking `origin/main` and DOCUMENT-005 changes were uncommitted. After handoff, the user authorized commit/push; DOCUMENT-005 was committed as `4cb9f94` and pushed to `origin/main`.

Tests added:

- `test/features/documents/application/new_document_factory_test.dart`: created-document defaults/trimming, UTC timestamp normalization, blank-title rejection, and unique bounded IDs (4 tests).
- `test/features/documents/presentation/document_library_page_test.dart`: FAB hidden while loading; title prompt creates/trims and shows the new card + SnackBar; blank validation and Cancel create nothing; storage failure preserves the existing library; pending save disables the FAB and then appends the document (4 new tests; existing empty/populated FAB visibility assertions updated).
- `test/app/app_document_library_test.dart`: creating from the Home UI persists a real document that a fresh `FileStoreDocumentRepository` can list/read (1 new test).

## Known limitations / blockers

- No Android device/emulator attached; debug APK was built but not installed or runtime-validated on-device.
- Remote CI status through `4cb9f94` was not verified in this environment.
- As delivered by DOCUMENT-005 (before DOCUMENT-006), the library supported list + create only; there was no open/delete/rename UI, viewer/editor, import/export, search, sort controls, pagination, AI, or cloud sync. The controller's `loadDocument`, `save`, and `delete` APIs were unexercised by the UI at that time.
- Creation feedback is a transient SnackBar; failure leaves `operationError` set until the next operation and offers no inline retry. A refresh starting after the dialog opens can cause `create` to return `false`.
- Titles are trimmed but have no explicit UI length limit beyond model/codec/repository behavior; generated IDs are independent of the title. New documents contain one empty section and no block-editing UI.
- The FAB is hidden during loading and error/stale-error states and disabled during any mutation (including delete/save, though those have no UI yet).
- Full library/documents remain in memory; any corrupt/malformed/unsupported-schema file still fails the whole list load; no database/index, migrations, payload-size limit, or performance measurement.
- `FileSystemFileStore` is app-private but unencrypted; no managed path convention, backup/restore, quota, cache eviction, or SAF import/export.
- DOCUMENT-005 changes were committed and pushed as `4cb9f94` with separate user authorization; the subsequent DOCUMENT-006 work was later committed and pushed as `9393629`, and DOCUMENT-007 followed.

## Documentation and state updated

- Added ADR-018.
- Updated README and architecture/design-system/roadmap/tech-stack/security docs for local creation and current limitations.
- Updated all `agent-system/state/` files: `DOCUMENT-004` recorded as committed/pushed at `ac396b0`; `DOCUMENT-005` recorded as completed but uncommitted/unpushed; test/build records refreshed (215 tests; APK 100,424,587 bytes); no task authorized/in progress; next action is suggestion-only.
- Corrected `agent-system/handoffs/DOCUMENT-004.md` to reflect post-push commit `ac396b0`.

## Remaining work within this task

None. Implementation, validation, docs, state, and handoff are complete.

## Suggested next task (not authorized)

`DOCUMENT-006` — Add a minimal read-only document viewer opened from the Home library: tapping a document card opens a Material 3 detail destination that loads the selected document through `DocumentLibraryController.loadDocument` and shows its title, provenance, updated date, and paragraph text (or empty-content guidance) with loading/error/back states; no editing, rename, delete, import/export, AI, or cloud sync.

**Required final state: STOPPED — waiting for user instruction.**
