# Handoff — DOCUMENT-003

- Status: completed (uncommitted)
- Agent/tool: OpenCode (deepseek-v4.1-flash-free)
- Date: 2026-12-25

## Summary

Added a pure-Dart `DocumentLibraryController` over `DocumentRepository` that owns document library state (sorted unmodifiable in-memory list, `loading`/`ready`/`error` status, typed `loadError`/`operationError`, `isMutating`), listener notifications, load/refresh, single-document read, and serialized create/save/delete mutations. Added `DocumentOperationException` to the sealed `DocumentException` hierarchy for unexpected controller-level failures. No UI, import/export engine, new dependency, or app-root/runtime wiring was added.

Added:

- `lib/features/documents/application/document_library_controller.dart` — `DocumentLibraryListener`, `DocumentLibraryStatus`, and `DocumentLibraryController(DocumentRepository)`.
- `test/features/documents/application/document_library_controller_test.dart` — 22 unit tests with an in-memory fake repository.
- `docs/decisions/ADR-016-document-library-controller.md` — decision record.

Modified:

- `lib/features/documents/domain/document_exceptions.dart` — added `DocumentOperationException`.

## Files changed

- Added: `lib/features/documents/application/document_library_controller.dart`, `test/features/documents/application/document_library_controller_test.dart`, `docs/decisions/ADR-016-document-library-controller.md`, `agent-system/handoffs/DOCUMENT-003.md`
- Modified: `lib/features/documents/domain/document_exceptions.dart`, `README.md`, `docs/ARCHITECTURE.md`, `docs/TECH_STACK.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `agent-system/state/PROJECT_STATE.md`, `agent-system/state/CURRENT_PHASE.md`, `agent-system/state/CURRENT_TASK.md`, `agent-system/state/ACTIVE_TASKS.md`, `agent-system/state/BLOCKERS.md`, `agent-system/state/NEXT_ACTIONS.md`
- Dependencies: none added/changed.
- Bootstrap note: `DOCUMENT-002` and earlier tasks were found committed/pushed through `d89787d`; stale state-file statements saying `DOCUMENT-002` was uncommitted were corrected in this task's state updates.

## Decisions

- ADR-016: keep the controller pure Dart (no Flutter/widget/platform imports), mirroring `SettingsController` and avoiding a state-management/DI package.
- Add `DocumentOperationException(message)` for unexpected load/read/mutation failures; typed repository `DocumentException`s are preserved unchanged in `loadError`/`operationError`.
- Initial state is `loading` with empty documents and no errors. `load()` and `refresh()` share one re-list path: notify `loading`, fetch `DocumentRepository.list()`, store a sorted unmodifiable list as `ready`, or record a typed error and set `error` while retaining the last successful list. A load generation token discards stale concurrent results; loads are ignored while disposed or while a mutation is in flight.
- `loadDocument(id)` performs a fresh repository read without changing library list/status and does not require a ready library; it returns `null` and records `operationError` on failure, clearing a prior error on the next call.
- `create`/`save`/`delete` require a ready, non-disposed controller with no other mutation in flight; they clear `operationError`, set `isMutating`, call the repository, and update the sorted list only after success (`create`/`save` upsert by ID; `delete` removes the ID). Failures leave the list unchanged and return `false`; results are discarded and no notifications are emitted if disposed mid-await.
- Non-goals confirmed: Material 3 library UI, `NexorApp`/`main.dart` composition/runtime wiring, import/export, search/sort/pagination, optimistic edits/rollback, soft delete, database/index/migrations, payload limits, new dependencies, and cross-controller concurrency.

## Validation actually run

| Command | Result |
|---|---|
| `C:\flutter\bin\dart format --output=none --set-exit-if-changed .` | Passed (exit 0; no files changed) |
| `flutter analyze` | Passed: No issues found! (25.2s) |
| `flutter test test/features/documents/application/document_library_controller_test.dart -r expanded` | Passed: 22 tests |
| `flutter test -r expanded` | Passed: 194 tests (172 existing + 22 new) |
| `flutter build apk --debug` | Not run for DOCUMENT-003; no Android/platform/runtime files changed |

The Dart managed by Flutter (`C:\flutter\bin\dart`) was used because `dart` on PATH resolves to a WinGet-installed SDK. No test failures occurred.

Not run: Android device/emulator build or runtime behavior; the earlier STORAGE-003 debug APK build network/Maven timeout remains an environment limitation. Untracked `android/.kotlin/` (Kotlin/Gradle cache) remains in the working tree and was left untouched.

## Known limitations / blockers

- The controller and document repository are not wired into `NexorApp`/`main.dart` or any UI; there is no presentation slice for documents.
- The controller holds the full loaded document list in memory; failed `load`/`refresh` retains the last successfully loaded list alongside `status == error`, and UI must present that stale-data semantic deliberately.
- Mutations are allowed only while `status == ready` and are serialized only within one controller instance; repository existence checks remain advisory and cross-instance/process concurrency is not addressed.
- Shared `operationError` is overwritten by whichever concurrent read/mutation fails last; concurrent reads are not serialized.
- No optimistic local edit/rollback beyond not applying failed repository results, no search/sort controls, pagination, soft delete/trash, database/index, migrations, payload limits, import/export engine, or new dependencies.
- `DOCUMENT-003` changes remain uncommitted/unpushed; commit/push requires separate user authorization.
- Existing environment issues remain: Git pushes require HTTP/1.1; GitHub API/CI verification timed out earlier; no Android device/emulator connected; `dart` on PATH is not the Flutter-managed Dart.

## Documentation and state updated

- `docs/decisions/ADR-016-document-library-controller.md`: accepted controller contract, state rules, error mapping, non-goals, consequences, validation notes.
- `docs/ARCHITECTURE.md`: documents feature summary, remaining gaps, and new "Document library controller (DOCUMENT-003; ADR-016)" section.
- `docs/ROADMAP.md`: Phase 3 status updated with DOCUMENT-003 delivered and remaining gaps.
- `docs/TECH_STACK.md`: document persistence bullet and State/Document model table rows updated.
- `docs/SECURITY.md`: noted controller keeps the loaded list in memory, surfaces typed failures, and changes no access/persistence boundary.
- `README.md`: maturity paragraph includes the pure-Dart document library controller and remaining gaps.
- `agent-system/state/PROJECT_STATE.md`, `CURRENT_PHASE.md`, `CURRENT_TASK.md`, `ACTIVE_TASKS.md`, `BLOCKERS.md`, `NEXT_ACTIONS.md`: updated for DOCUMENT-003 completion, accurate commit state (`d89787d` for DOCUMENT-002, DOCUMENT-003 uncommitted), limitations, and next suggestion.
- `agent-system/handoffs/DOCUMENT-003.md` (this file).

## Remaining work within this task

None in code scope. Commit/push and runtime/UI adoption await separate authorization.

## Suggested next task (not authorized)

`DOCUMENT-004` — Deliver a Material 3 document library on the Home destination backed by local persistence: wire `FileStoreDocumentRepository(FileSystemFileStore())` and `DocumentLibraryController` into the app composition root (`lib/main.dart` / `NexorApp`), load at startup, and render loading/error/empty/list states over the controller; no create/delete UI, editor, import/export, or cloud sync. Do not begin it without a separate user instruction.

**Required final state: STOPPED — waiting for user instruction.**
