# ADR-033: Paragraph notes in the viewer

- Status: Accepted
- Date: 2026-12-26
- Related task: DOCUMENT-019

## Context

The canonical model v1 (ADR-014) has no annotation entity, and the viewer (ADR-019) is read-only. Readers need a way to write short notes on a paragraph and read them again after closing the app. Editing the canonical document to store notes would change the imported document content, change the versioned document JSON schema, and require a migration layer that does not exist yet.

The project requires that original imported files and document data are preserved. Notes are user-added commentary, not document content, so they belong in a separate local store keyed by document and paragraph.

## Decision

- Store one note per paragraph, keyed by the paragraph ID. A note has `paragraphId`, trimmed non-blank `text` (at most 2000 characters), and UTC `createdAt`/`updatedAt` timestamps with `updatedAt >= createdAt`. Notes are pure-Dart domain objects (`lib/features/documents/domain/document_note.dart`).
- Keep notes out of the canonical document JSON. A new `DocumentNoteRepository` contract (`read`, `write`, `delete`) stores notes per document. `FileStoreDocumentNoteRepository` writes one JSON file per document at `document_notes/notes-<hex UTF-8 document id>.json` using the same hex file-name scheme and 120-byte ID limit as `FileStoreDocumentRepository`. The notes payload has its own `schemaVersion: 1`, strict field checking, a matching `documentId`, no duplicate paragraph notes, and UTC timestamps. A missing file means "no notes"; `delete` is idempotent.
- `DocumentNoteEditor` (pure Dart, injectable clock) applies edits in memory: `save` trims and validates text, creates a note with `createdAt = updatedAt = now`, or updates an existing note in place while keeping its `createdAt` and position in the list; `remove` deletes a note by paragraph ID.
- The viewer loads notes after the document becomes ready when a `DocumentNoteRepository` is supplied. A note load failure shows a SnackBar and does not fail the viewer. Each visible paragraph gets a compact trailing Material 3 `IconButton` (`note_add_outlined`, tooltip `Add note`; or `sticky_note_2_outlined`, tooltip `Edit note`) keyed `document-viewer-note-button-<paragraphId>`. A saved note renders under its paragraph as a `tertiaryContainer` Material 3 `Card` keyed `document-viewer-note-<paragraphId>` with a "Note" label and the note text. Because the controls live inside `_ViewerContent`, they scale with the existing zoom presentation.
- Tapping the note action opens a Material 3 `AlertDialog` (`DocumentNoteDialog`: `Add note`/`Edit note` title, multiline `Note` field with 2000-character counter and `Enter a note` validation, Cancel, Save, and Delete only when a note exists). Saving calls `DocumentNoteEditor.save` and `DocumentNoteRepository.write` with the full note list; deleting calls `remove` and `write`. While writing, note buttons are disabled and a token discards stale completions. Success shows `Note saved` or `Note removed`; storage failures show typed, non-secret guidance and keep the previous notes. Notes stay untrimmed until saved, and Cancel or an unchanged choice makes no repository call.
- Notes can be edited while the viewer is ready even if the library list is stale, because notes do not use `DocumentLibraryController.save`. Deleting a document still pops the viewer, and then removes that document's saved notes; a cleanup failure shows a separate SnackBar.
- `NexorApp`, `createNexorRouter`, and `main.dart` now require/pass a `DocumentNoteRepository` (`FileStoreDocumentNoteRepository(FileSystemFileStore())` in production). `DocumentLibraryPage` and `DocumentViewerPage` accept it as an optional parameter; when it is absent, note actions and note cards are hidden.
- Non-goals: highlighting or selecting text ranges, multiple notes per paragraph, a viewer-wide notes list, exporting or sharing notes, editing document content, changing the canonical model or document JSON schema, migrations, note search, AI, cloud sync, new dependencies, or platform/Kotlin changes.

## Rationale

A separate, versioned notes file keeps the canonical document and its imported content unchanged, avoids a schema migration, and keeps the notes store small and independent. Keying one note by paragraph ID avoids note ID generation and keeps rendering and ordering deterministic. A compact icon per paragraph is discoverable, keyboard- and screen-reader-accessible through tooltips, and fits the existing reading column.

## Consequences

- The canonical document files stay byte-for-byte unchanged when notes are added, edited, or removed.
- Notes are lost if the notes file is deleted or is unreadable; a schema-version error from a newer app version propagates as a typed viewer note-load error instead of being silently discarded.
- Notes for paragraphs that no longer exist in the document remain in the notes file but are not shown.
- Deleting a document removes its notes only after the document delete succeeds; if that cleanup fails, orphaned notes remain in `document_notes/` and are not shown anywhere.
- New local files under `document_notes/` are added, but no new dependencies, network access, permissions, logging, or Kotlin/platform code are added.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed (82 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test -r compact`: passed (298 tests: 263 prior + 35 new note tests).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed (52 tests).
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 64.0s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,709,477 bytes, timestamp 12/26/2026 9:20 AM).
- No Android device/emulator was attached, so on-device rendering and touch behavior of the note controls were not executed.
