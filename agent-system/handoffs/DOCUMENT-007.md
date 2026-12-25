# Handoff — DOCUMENT-007

- Status: completed (committed and pushed as `5ada3ed` with user authorization; deletion flow followed in `DOCUMENT-008`)
- Agent/tool: opencode
- Date: 2026-12-25

## Summary

- Added a minimal title-only document rename flow from the DOCUMENT-006 paragraph viewer, following the suggested next task and `ADR-020`.
- Added pure-Dart `DocumentRenamer`: trims the supplied title, rejects blank/whitespace-only titles with `InvalidDocumentException`, and returns a document copy with the new title and UTC `updatedAt` from an injectable clock while preserving ID, provenance, authors, pages, sections, and `createdAt`. Domain validation rejects an `updatedAt` earlier than `createdAt`.
- Added a prefilled Material 3 `RenameDocumentDialog` ("Rename document", autofocus title field, "Enter a title" validation, Cancel/Rename, trimmed result or `null`).
- Wired the viewer app bar: when the viewer is ready and `DocumentLibraryController.status == ready`, an edit icon with tooltip "Rename document" opens the prompt. Rename is hidden during viewer loading/error and when the library is in its stale-refresh error state because `save` requires a ready library.
- Unchanged trimmed titles close the prompt without saving. A changed title is saved through `DocumentLibraryController.save`; while saving, an app-bar progress indicator replaces the action and a token discards stale completions. Success updates the viewer's local document/title/metadata and shows SnackBar `Renamed to "<title>"`; the controller's upsert/notify updates the covered Home library so back navigation shows the new title/date without a separate refresh. Failures leave the title and stored document unchanged with typed non-secret SnackBar guidance.
- `DocumentLibraryPage` accepts an optional `DocumentRenamer` and passes it to the viewer for deterministic tests.
- Tests added: 4 `DocumentRenamer` unit tests, 4 page rename widget tests (success + library update, blank/cancel/unchanged, storage failure, in-flight busy state), and 1 app integration test (real `FileStoreDocumentRepository` rename persisted across a fresh repository instance); total suite is 229 tests.

## Files changed

- `lib/features/documents/application/document_renamer.dart` (new)
- `lib/features/documents/presentation/rename_document_dialog.dart` (new)
- `lib/features/documents/presentation/document_viewer_page.dart` (rename action, prompt, save/busy/error/success handling)
- `lib/features/documents/presentation/document_library_page.dart` (optional renamer pass-through, doc comment)
- `test/features/documents/application/document_renamer_test.dart` (new)
- `test/features/documents/presentation/document_library_page_test.dart` (fake update support, 4 rename widget tests)
- `test/app/app_document_library_test.dart` (rename persistence integration test)
- `docs/decisions/ADR-020-local-document-rename-flow.md` (new)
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
- `agent-system/handoffs/DOCUMENT-004.md` and `DOCUMENT-005.md` (historical post-push status corrections)
- `agent-system/handoffs/DOCUMENT-006.md` (post-push status correction to `9393629`)
- `agent-system/handoffs/DOCUMENT-007.md` (new)
- Repository memory restored for `DOCUMENT-006` (pushed as `9393629`) after the user's explicit "commit, push and continue" instruction; `main` equaled `origin/main` at `9393629` when DOCUMENT-007 was completed. On a later "commit, push and continue" instruction, `DOCUMENT-007` was committed as `5ada3ed` and pushed to `origin/main` (`9393629..5ada3ed`); DOCUMENT-008 followed.

## Decisions

- Adopted `ADR-020`: title-only rename via existing `DocumentLibraryController.save`; pure-Dart renamer with injectable clock; prefilled Material 3 `AlertDialog`; app-bar edit action; no optimistic update; local viewer update plus covered-library update via controller notification.
- Chose to hide rename when the library is not `ready` rather than expose an action that `save` must refuse.
- Treated unchanged trimmed titles as a silent no-op (no repository write, no success message).
- Added optional `DocumentRenamer` injection on `DocumentLibraryPage`/`DocumentViewerPage`, matching the existing optional `NewDocumentFactory` pattern for deterministic tests.
- Kept content read-only, IDs/file names unchanged, and no domain/codec/repository/controller changes; no new dependencies or platform/Kotlin changes.

## Validation actually run

- `C:\flutter\bin\dart.bat format lib test` — passed (68 files, 0 changed).
- `C:\flutter\bin\flutter.bat analyze` — passed (no issues found).
- `C:\flutter\bin\flutter.bat test -r expanded` — passed (229 tests: 220 prior + 4 `DocumentRenamer` unit tests + 4 page rename widget tests + 1 app rename integration test).
- `C:\flutter\bin\flutter.bat build apk --debug --target-platform android-arm64` — passed in 15.1s; `build/app/outputs/flutter-apk/app-debug.apk` is 100,442,239 bytes.
- `adb devices -l` (via `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`) — no device/emulator attached; installation/on-device run not performed.
- Git before this task: user authorized "commit, push and continue"; `DOCUMENT-006` was committed as `9393629` and pushed to `origin/main` (`4cb9f94..9393629`) with `git -c http.version=HTTP/1.1 push origin main`, then `HEAD` and `origin/main` both resolved to `9393629d68aa02850517bb62337c82fe5c8d8b7f`. `DOCUMENT-007` changes were present only in the working tree at handoff time, then were committed and pushed as `5ada3ed` with later user authorization.

## Known limitations / blockers

- Rename is title-only and content remains read-only; no content editing, delete UI (deletion was later added by DOCUMENT-008), import/export/share, section/page navigation, TOC (minimal titled-section table of contents was later added by DOCUMENT-009), search, zoom, annotations, AI, or cloud sync.
- Rename is unavailable when the library is not ready (loading/error/stale-refresh), including retained-card viewing after a failed refresh; returning to Home and retrying restores it.
- Unchanged titles are a no-op. Saving is not optimistic; the new title appears only after `save` succeeds.
- Leaving the viewer while a rename save is pending still lets the controller complete and update the library, but the disposed viewer shows no local feedback. No external-writer conflict detection exists; mutations serialize only within one controller instance.
- No title-length cap beyond non-blank domain validation. Renaming does not change document IDs or file names.
- The viewer loads once on open/Retry and does not live-refresh external storage changes. It remains a full-screen route with no router/deep links/keyboard layout customization.
- Full library remains in memory; no database/index, migrations, or payload-size limits. No Android device/emulator was attached, so on-device behavior is unvalidated. Remote CI status through `9393629` (before the later `5ada3ed` push) was not verified.
- `DOCUMENT-007` changes were later committed and pushed as `5ada3ed` with separate user authorization.

## Documentation and state updated

- Added `docs/decisions/ADR-020-local-document-rename-flow.md`.
- Updated `README.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/TECH_STACK.md`, `docs/SECURITY.md`, and `docs/DESIGN_SYSTEM.md` for the rename flow and current status.
- Updated all `agent-system/state/*` files: recorded `DOCUMENT-006` push at `9393629`, `DOCUMENT-007` complete but uncommitted/unpushed at handoff time, total test count 229, build result, rename behavior/limitations, and suggested `DOCUMENT-008`.
- After the later authorized push, the active state files were updated again to record `DOCUMENT-007` at `5ada3ed` and `DOCUMENT-008` as the new uncommitted task.
- Corrected `agent-system/handoffs/DOCUMENT-004.md`, `DOCUMENT-005.md`, and `DOCUMENT-006.md` to reflect their later commit/push history through `9393629`.

## Remaining work within this task

- None; documentation and state are complete.

## Suggested next task (not authorized)

- `DOCUMENT-008` — Add a minimal local document delete flow: provide a Material 3 delete action (for example, in the viewer app bar), require a destructive confirmation dialog that names the document, call `DocumentLibraryController.delete`, and on success pop the viewer so the library shows the removed document; on failure keep the document and show non-destructive typed guidance. No undo/trash, content editing, rename from cards, import/export, AI, or cloud sync.

**Required final state: STOPPED — waiting for user instruction.**
