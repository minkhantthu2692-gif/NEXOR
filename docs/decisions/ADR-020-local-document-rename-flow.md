# ADR-020: Local document title rename from the viewer

- Status: Accepted
- Date: 2026-12-25
- Related task: DOCUMENT-007

## Context

DOCUMENT-006 delivered a paragraph-only document viewer opened from tappable Home library cards. It could display metadata and content but offered no way to correct a document's title, and `DocumentLibraryController.save` existed with unit coverage but no UI caller. A small title-only edit flow was needed without introducing a content editor, deletion, import/export, multi-field metadata editing, or a new state-management approach.

## Decision

- Add pure-Dart `DocumentRenamer` in `lib/features/documents/application/document_renamer.dart`:
  - `rename(document, title:)` trims the supplied title and rejects blank/whitespace-only titles with `InvalidDocumentException`;
  - it returns a copy with the new title and an injectable-clock `updatedAt` normalized to UTC;
  - the document ID, provenance, authors, pages, sections, and `createdAt` are preserved;
  - domain validation still rejects an `updatedAt` earlier than `createdAt`.
- Add `RenameDocumentDialog` / `showRenameDocumentDialog` in `lib/features/documents/presentation/rename_document_dialog.dart`:
  - a Material 3 `AlertDialog` titled "Rename document" with an autofocus "Title" field prefilled with the current title;
  - blank input shows "Enter a title"; Cancel returns `null`; Rename returns the trimmed title.
- Wire the flow through `DocumentViewerPage`:
  - when the viewer is ready and the library controller is `ready`, the app bar shows an edit icon (`Icons.edit_outlined`) with tooltip "Rename document";
  - the action is hidden during viewer loading/error and when the library is in its stale-refresh error state, because `DocumentLibraryController.save` requires a ready library;
  - an unchanged trimmed title closes the prompt without calling the repository or showing success feedback;
  - an accepted title is built by an optional injected `DocumentRenamer` (default instance otherwise) and saved with `DocumentLibraryController.save`;
  - while saving, the app bar replaces the edit action with a small progress indicator and a token discards stale completions; duplicate rename actions are not possible;
  - on success, the viewer updates its displayed document, title, and updated date and shows SnackBar `Renamed to "<title>"`. The controller's post-save upsert/notify updates the covered library, so back navigation shows the new title/date without a separate refresh;
  - on failure, the viewer title and stored document stay unchanged and a typed, non-secret SnackBar message is shown (missing, storage, invalid title, operation, or fallback);
  - leaving the viewer while a save is pending still lets the controller finish and update the library, but the disposed page shows no local feedback.
- `DocumentLibraryPage` accepts an optional `DocumentRenamer` and passes it to the viewer for deterministic widget tests, matching the existing optional `NewDocumentFactory` injection pattern.
- Non-goals: content editing, rename via library cards, batch rename, authors/metadata editing, delete/trash, import/export/share, version history, conflict detection, AI, cloud sync, schema/codec/repository/controller changes, new dependencies, or platform/Kotlin changes.

## Rationale

Reusing `DocumentLibraryController.save` keeps persistence, serialized mutations, and in-memory library updates at the existing application boundary. Keeping title transformation in a small pure-Dart class makes trimming, timestamp behavior, and data preservation directly testable without widgets. A prefilled Material 3 dialog is the smallest discoverable correction flow and avoids building a general editor. Hiding rename during stale-error states is honest about the controller's ready-library requirement instead of offering a button that can only fail.

## Consequences

- `DocumentLibraryController.save` is now exercised by the UI during rename; `delete` remains unexercised.
- Rename changes only metadata title and UTC `updatedAt`; it never changes document IDs, file names, provenance, authors, pages, sections, or blocks. No separate repository method is needed.
- Rename is unavailable while the library is not ready, including retained-card viewing after a failed refresh. Returning to Home and retrying the library load restores the action.
- Unchanged titles are a no-op. There is no optimistic UI update: the new title appears only after `save` succeeds.
- Saving serializes within the controller instance, but there is no cross-instance/file conflict detection; an external writer can still race with a rename.
- The dialog and action add no new dependencies, routes, or platform code. The viewer remains a paragraph-only reader with a single title-level mutation.

## Validation notes

- `dart format lib test`: passed, 68 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r expanded`: passed, 229 tests (220 prior + 4 `DocumentRenamer` unit tests + 4 page rename widget tests + 1 app rename integration test).
- `flutter build apk --debug --target-platform android-arm64`: passed in 15.1s, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,442,239 bytes).
- No Android device/emulator was attached, so installation and on-device runtime behavior were not validated; remote CI was not verified from this environment.
- `DOCUMENT-006` was committed and pushed as `9393629` with separate user authorization before this task began.
