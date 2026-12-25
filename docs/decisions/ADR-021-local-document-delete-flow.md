# ADR-021: Confirmed local document deletion from the viewer

- Status: Accepted
- Date: 2026-12-25
- Related task: DOCUMENT-008

## Context

DOCUMENT-003 delivered `DocumentLibraryController.delete` with unit coverage, and DOCUMENT-006/DOCUMENT-007 delivered a paragraph viewer with local title rename. Users could create, open, and rename documents but could not remove them from the local library. A minimal delete flow was needed without introducing undo/trash, batch deletion, delete actions on library cards, content editing, import/export, or a new state-management approach.

## Decision

- Add `DeleteDocumentDialog` / `showDeleteDocumentDialog` in `lib/features/documents/presentation/delete_document_dialog.dart`:
  - a Material 3 `AlertDialog` with an error-colored delete icon and title "Delete document?";
  - content explicitly names the document and warns that deletion cannot be undone: `Delete "<title>" from this device? This can't be undone.`;
  - Cancel returns `false`/dismisses; an error-styled Delete button returns `true`; barrier/back dismissal is treated as cancellation.
- Wire deletion through `DocumentViewerPage`:
  - when the viewer is ready and the library controller is `ready`, the app bar shows a delete icon (`Icons.delete_outline`) with tooltip "Delete document" alongside the rename action;
  - delete and rename are hidden during viewer loading/error and stale-refresh library states, because `DocumentLibraryController.delete` requires a ready library;
  - confirming calls `DocumentLibraryController.delete(document.id)`;
  - while deletion is pending, an app-bar progress indicator replaces both actions and a token discards stale completions; duplicate delete/rename actions are not possible;
  - on success, the controller removes the document from the in-memory library and the viewer pops back to Home, where SnackBar `Deleted "<title>"` confirms the removal;
  - on failure, the viewer remains open, the displayed and stored document stay unchanged, and typed, non-secret SnackBar guidance is shown (missing, storage, operation, or fallback);
  - leaving the viewer while deletion is pending still lets the controller finish; the disposed page shows no local feedback.
- `DocumentLibraryPage` does not add its own delete action; deletion is initiated only from the opened viewer. The covered library updates through the controller's post-delete removal/notify behavior.
- Non-goals: undo/trash/soft delete, batch deletion, delete from library cards, content editing, rename from library cards, import/export/share, version history, conflict detection, AI, cloud sync, schema/codec/repository/controller changes, new dependencies, or platform/Kotlin changes.

## Rationale

Reusing `DocumentLibraryController.delete` keeps hard deletion, serialized mutations, and in-memory library updates at the existing application boundary. A destructive confirmation dialog that names the document and warns that the action cannot be undone is the smallest safe Material 3 flow and avoids building trash, undo history, or a general document management UI. Hiding delete when the library is not ready is honest about the controller's ready-library requirement instead of offering an action that can only fail. Popping to the updated library after success makes the removal visible immediately.

## Consequences

- `DocumentLibraryController.delete` is now exercised by the UI; `loadDocument`, `save`, and `delete` all have UI callers.
- Deletion is a hard delete of the matching per-document file. There is no trash, undo, or backup/restore.
- Delete is unavailable while the library is not ready, including retained-card viewing after a failed refresh. Returning to Home and retrying the library load restores the action.
- Deletion is not optimistic; the library list changes only after the repository succeeds. The viewer remains visible while deletion is pending.
- Mutations serialize within one controller instance, but there is no cross-instance/file conflict detection; an external writer can still race with a delete.
- The dialog and action add no new dependencies, routes, or platform code. No domain/codec/repository/controller changes were needed.

## Validation notes

- `dart format lib test`: passed, 69 files, 0 changed (final check after formatting test edits).
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r compact`: passed, 234 tests (229 prior + 4 page delete widget tests + 1 app delete integration test).
- `flutter build apk --debug --target-platform android-arm64`: passed in 22.3s, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,446,079 bytes).
- No Android device/emulator was attached, so installation and on-device runtime behavior were not validated; remote CI was not verified from this environment.
- Before this task began, the user authorized "commit, push and continue"; DOCUMENT-007 was committed as `5ada3ed` and pushed to `origin/main` (`9393629..5ada3ed`). DOCUMENT-008 was the continued task; on a later "continue, commit and push" instruction it was committed as `e52a4ee` and pushed to `origin/main` (`5ada3ed..e52a4ee`).
