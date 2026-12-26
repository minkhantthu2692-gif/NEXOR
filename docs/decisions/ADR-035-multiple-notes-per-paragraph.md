# ADR-035: Multiple notes per paragraph

- Status: Accepted
- Date: 2026-12-26
- Related task: DOCUMENT-021

## Context

DOCUMENT-019 (ADR-033) stored one note per paragraph, keyed by `paragraphId`. Several reader comments on the same paragraph were not possible, and the note dialog's edit/delete action was tied to the paragraph's single note. DOCUMENT-020 (ADR-034) then added a read-only notes overview that listed one row per annotated paragraph and jumped to that paragraph.

The notes store is separate from the canonical document JSON (original document data stays unchanged). Allowing several notes per paragraph requires identifying notes independently from their paragraph in the domain model, the editor, the codec, the viewer, and the overview. Existing installed notes files must keep loading.

## Decision

- `DocumentNote` gains a required non-blank `id` next to `paragraphId`. Validation and trimming stay the same: non-blank trimmed text up to 2000 characters, UTC timestamps with `updatedAt >= createdAt`. Value equality/hash include `id`. Nothing in the canonical document model or document JSON changes.
- Notes payload schema version bumps to `2`. The top-level shape stays `schemaVersion`, `documentId`, `notes`; each note adds `id`. Version 2 allows several notes for the same paragraph and rejects duplicate note IDs, missing/blank IDs, unknown/missing fields, wrong types, non-UTC timestamps, and mismatched documents. `decode` still accepts legacy `schemaVersion: 1` payloads, which have no `id`; each decoded note gets `id = paragraphId`, and duplicate paragraphs in version 1 are still rejected. `UnsupportedDocumentSchemaException.supportedVersion` is `2`. The notes file path, file-name scheme, ID limit, and error wrapping in `FileStoreDocumentNoteRepository` are unchanged.
- `DocumentNoteEditor` works on note IDs:
  - `add(notes, {paragraphId, text})` validates/trims text, generates an ID (default `note-<base36 microseconds>-<32 hex random>`, injectable `idGenerator` for tests), rejects a generated ID that already exists, and appends the note, so one paragraph can hold many notes in stored order.
  - `update(notes, {noteId, text})` edits the note with that ID in place, keeping its ID, paragraph ID, `createdAt`, and stored position, updating `updatedAt` (clamped to `createdAt` on clock skew); an unknown ID or invalid text throws `InvalidDocumentException`.
  - `remove(notes, {noteId})` removes only that note; a missing ID returns the same list.
- Viewer note state is an ordered `List<DocumentNote>` (stored order); per-paragraph grouping is derived in presentation. Under each paragraph the viewer renders all of its notes in stored order. Every note card (`DocumentViewerPage.noteCardKey(noteId)` = `document-viewer-note-<noteId>`) has an edit `IconButton` (`DocumentViewerPage.noteEditButtonKey(noteId)`, tooltip `Edit note`) that opens the existing `DocumentNoteDialog` for that note (Delete available). The paragraph keeps an always-present add button (`DocumentViewerPage.noteButtonKey(paragraphId)`, tooltip `Add note`; the old per-paragraph `Edit note` toggle is gone because a paragraph no longer has one note). Saving/deleting writes the full updated note list through `DocumentNoteRepository.write` with the existing in-flight guard/staleness token and `Note saved`/`Note removed` feedback; errors keep the previous notes.
- `DocumentLibraryPage` accepts an optional `DocumentNoteEditor` and forwards it to the viewer for deterministic widget tests; `NexorApp`/router/app-shell wiring and the production `DocumentNoteEditor` are unchanged.
- Notes overview rows are keyed by note ID (`DocumentViewerPage.notesSheetItemKey(noteId)` = `document-viewer-notes-item-<noteId>`) and ordered by visible paragraph order, then stored note order within a paragraph. The count is the number of matching notes. Tapping a row still pops the paragraph ID and scrolls that paragraph into view.
- Non-goals: text-range highlights/selection, note reordering/pinning, editing/deleting from the overview, note search/filtering/export/share, grouping by section, canonical document model/JSON schema changes, migrations of canonical documents, new dependencies, or platform/Kotlin changes.

## Rationale

A generated note ID decouples notes from their paragraph so several notes can coexist, be edited/deleted independently, and keep deterministic stored order. A versioned payload with a version 1 read path keeps existing notes readable without a separate migration step or a rewrite of untouched files. Putting the edit action on each card makes it unambiguous which note is edited and keeps the paragraph-level add action always visible.

## Consequences

- Users can add several notes to one paragraph, edit or delete one without touching the others, and see every note as its own overview row; selecting a row still jumps to the paragraph.
- Notes files written by this version use `schemaVersion: 2`. Files are rewritten on the next note save/edit/delete; older app versions that only understand version 1 will report an unsupported notes schema instead of silently discarding notes.
- Legacy version 1 notes decode with the paragraph ID as note ID. If such notes are written back, they are stored in version 2 form.
- Canonical document JSON stays byte-for-byte unchanged by note operations.
- No new dependencies, network access, permissions, logging, or Kotlin/platform code are added.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed (82 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test -r compact`: passed (309 tests: 300 prior + 9 net new/updated tests across domain, editor, codec, repository, and page widget suites).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed (56 tests).
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 36.4s, total 44.7s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,718,431 bytes).
- No Android device/emulator was attached, so on-device rendering and touch behavior of the multi-note actions were not executed.
