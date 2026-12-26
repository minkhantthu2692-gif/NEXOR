# Handoff — DOCUMENT-019

- Status: implementation, tests, ADR-033, documentation, state updates, and handoff completed; feature commit `0431ca4` pushed to `origin/main` with explicit user authorization, together with the state/handoff follow-up commit.
- Agent/tool: Buffy (Freebuff)
- Date: 2026-12-26

## Summary

- The user authorized task `DOCUMENT-019` (annotations or notes in the document viewer).
- Chosen scope: one short reader note per paragraph, saved in a separate local notes store keyed by document and paragraph. Notes never change the canonical document JSON or its schema (non-destructive; no migration needed).
- Added:
  - pure-Dart `DocumentNote` (trimmed non-blank text, max 2000 characters, UTC `createdAt`/`updatedAt` with `updatedAt >= createdAt`, `copyWith`, value equality);
  - pure-Dart `DocumentNoteRepository` (`read`, `write`, `delete`; missing file reads as empty; delete is idempotent);
  - pure-Dart `DocumentNoteEditor` with injectable clock (`save` creates or updates a note in place while keeping `createdAt` and list order; `remove` deletes by paragraph ID);
  - strict `DocumentNoteJsonCodec` with its own `schemaVersion: 1` payload (`schemaVersion`, `documentId`, `notes`) rejecting malformed JSON, wrong types, unknown/missing fields, non-UTC timestamps, notes for a different document, and duplicate paragraph notes;
  - `FileStoreDocumentNoteRepository` storing `document_notes/notes-<lowercase hex of UTF-8 document id>.json` with the same 120-byte ID limit and hex safety scheme as documents; typed `DocumentStorageException` on I/O, malformed, or mismatched data; `UnsupportedDocumentSchemaException` propagates;
  - Material 3 `DocumentNoteDialog` (`Add note`/`Edit note`, multiline field with counter and `Enter a note` validation, Cancel, Save, Delete only when a note exists);
  - viewer integration: notes load after the document is ready (a read failure shows a SnackBar and leaves the document readable); each visible paragraph shows a compact trailing add/edit note `IconButton` and a saved note renders as a `tertiaryContainer` Material 3 `Card` beneath it; note buttons are disabled while saving; success shows `Note saved`/`Note removed`; storage failures show typed, non-secret SnackBar guidance and keep the previous notes; confirmed document deletion removes that document's note file after the document is deleted, with a separate SnackBar if cleanup fails;
  - app wiring: `NexorApp`, `createNexorRouter`, and `main.dart` now require/pass `DocumentNoteRepository` (`FileStoreDocumentNoteRepository(FileSystemFileStore())` in production); `DocumentLibraryPage` and `DocumentViewerPage` accept it as optional, and without it note controls/cards are hidden.

## Files changed

New:

- `lib/features/documents/domain/document_note.dart`
- `lib/features/documents/domain/document_note_repository.dart`
- `lib/features/documents/application/document_note_editor.dart`
- `lib/features/documents/data/document_note_json_codec.dart`
- `lib/features/documents/data/file_store_document_note_repository.dart`
- `lib/features/documents/presentation/document_note_dialog.dart`
- `docs/decisions/ADR-033-paragraph-notes-in-the-viewer.md`
- `test/features/documents/domain/document_note_test.dart`
- `test/features/documents/application/document_note_editor_test.dart`
- `test/features/documents/data/document_note_json_codec_test.dart`
- `test/features/documents/data/file_store_document_note_repository_test.dart`
- `agent-system/handoffs/DOCUMENT-019.md` (this file)

Modified:

- `lib/features/documents/presentation/document_viewer_page.dart`
- `lib/features/documents/presentation/document_library_page.dart`
- `lib/app/app.dart`
- `lib/app/routing/app_router.dart`
- `lib/main.dart`
- `test/features/documents/presentation/document_library_page_test.dart`
- `test/app/app_document_library_test.dart`
- `test/app/app_routing_test.dart`
- `test/app/app_shell_test.dart`
- `test/design_system/nexor_theme_test.dart`
- `test/features/settings/presentation/settings_page_test.dart`
- `test/widget_test.dart`
- `docs/ARCHITECTURE.md`
- `docs/ROADMAP.md`
- `docs/SECURITY.md`
- `docs/TECH_STACK.md`
- `README.md`
- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`
- `agent-system/state/PROJECT_STATE.md`
- `quick-start-prompt.md`

## Decisions

- Adopted `ADR-033`: per-paragraph notes live in a separate local, versioned store (`document_notes/notes-<hex id>.json`) instead of the canonical document JSON, so the imported/canonical document is never changed by annotating it and no document schema migration is needed.
- One note per paragraph, keyed by paragraph ID; no note ID generation.
- Notes may be added/edited while the library list is stale because they do not use `DocumentLibraryController.save`; document deletion removes the note file only after the document delete succeeds.
- Richer annotations (text-range highlights, multiple notes per paragraph, a notes overview, note search, export/share) are non-goals for this task.

## Tests added

- 27 unit tests: `document_note_test.dart` (5), `document_note_editor_test.dart` (6), `document_note_json_codec_test.dart` (7), `file_store_document_note_repository_test.dart` (9).
- 7 widget tests in `document_library_page_test.dart`: add/edit note without changing the document; reject blank note and cancel; delete note from edit dialog; storage error on save keeps previous state; note load error does not fail the viewer; note actions hidden without a repository; document deletion removes saved notes.
- 1 app integration test in `app_document_library_test.dart`: add a note through the routed viewer, verify persistence in the notes store, verify the document JSON is unchanged, reopen the document and show the saved note.
- Existing app test call sites updated to pass `documentNoteRepository` to the now-required `NexorApp` parameter.

## Validation actually run

- `dart format --output=none --set-exit-if-changed .`: passed (82 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test -r compact`: passed, 298 tests (263 prior + 35 new).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 52 tests.
- `flutter test` on the four new note unit test files: passed, 27 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 64.0s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,709,477 bytes, timestamp 12/26/2026 9:20 AM).
- No Android device/emulator was attached, so on-device rendering and touch behavior of the note controls were not executed.

## Known limitations / blockers

- No on-device runtime validation yet.
- Notes are lost if the notes file is deleted or unreadable. A notes file written by a newer schema version surfaces as a note-load error.
- Notes for paragraphs that no longer exist remain stored but are not shown.
- If note-file cleanup after deleting a document fails, orphaned notes remain in `document_notes/` and are not shown anywhere; the UI shows a separate SnackBar.
- Remote CI run status through `0431ca4` has not been verified.

## Documentation and state updated

- `docs/decisions/ADR-033-paragraph-notes-in-the-viewer.md` (new), `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `docs/TECH_STACK.md`, `README.md`.
- All `agent-system/state/*` files and `quick-start-prompt.md`.

## Remaining work within this task

- None for `DOCUMENT-019`. Feature commit `0431ca4` and the state/handoff follow-up commit were pushed to `origin/main` with explicit user authorization.

## Suggested next task (not authorized)

- `DOCUMENT-020` (notes overview or richer annotations such as text-range highlights), `EDITOR-001` (content editor prototype), or `STORAGE-004` (database adapter/SAF import-export). Await explicit user authorization.

**Required final state: STOPPED — waiting for user instruction.**
