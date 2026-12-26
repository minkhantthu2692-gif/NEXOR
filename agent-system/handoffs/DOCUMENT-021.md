# Handoff — DOCUMENT-021

- Status: implementation, tests, ADR-035, documentation, state updates, and handoff completed; feature commit `d2d4384` pushed to `origin/main` with explicit user authorization, together with the state/handoff follow-up commit.
- Agent/tool: Buffy (Freebuff)
- Date: 2026-12-26

## Summary

- The user authorized task `DOCUMENT-021` with the chosen variant **multiple notes per paragraph** (text-range highlights deferred), with commit and push.
- `DocumentNote` gains a required non-blank `id` next to `paragraphId`; validation, trimming, and timestamp rules stay the same, and equality includes `id`.
- Notes payload is now `schemaVersion: 2` with per-note `id`; several notes for one paragraph are allowed and duplicate note IDs are rejected. `decode` still accepts version 1 payloads (no `id`: decoded with `id = paragraphId`, duplicate paragraphs still rejected). `UnsupportedDocumentSchemaException.supportedVersion` is `2`. The notes file path/ID limit/hex naming/error wrapping are unchanged.
- `DocumentNoteEditor` now exposes `add(notes, {paragraphId, text})`, `update(notes, {noteId, text})`, and `remove(notes, {noteId})`, with an injectable `clock` and `idGenerator` (default ID `note-<base36 micros>-<32 hex random>`). `add` appends, so multiple notes per paragraph are stored in order; duplicate generated IDs, unknown note IDs, blank/oversized text, and blank IDs throw `InvalidDocumentException`; `updatedAt` clamps to `createdAt` on clock skew.
- Viewer: notes are held as an ordered `List<DocumentNote>`. Each paragraph renders all of its note cards (`noteCardKey(noteId)`) in stored order, each card has its own edit button (`noteEditButtonKey(noteId)`, tooltip `Edit note`) opening the existing `DocumentNoteDialog` with Delete, and each paragraph keeps an always-present add button (`noteButtonKey(paragraphId)`, tooltip `Add note`). The previous per-paragraph `Edit note` toggle is gone. Writes still save the full list, keep the staleness guard, and show `Note saved`/`Note removed`.
- Notes overview rows are keyed by note ID (`notesSheetItemKey(noteId)`) and ordered by visible paragraph order, then stored note order; tapping a row still jumps to its paragraph. The count is the number of matching notes.
- `DocumentLibraryPage` accepts an optional `DocumentNoteEditor` and forwards it to the viewer; app root/router wiring is unchanged. Canonical document JSON stays unchanged by note edits.

## Files changed

Feature commit `d2d4384`:

- `lib/features/documents/domain/document_note.dart`
- `lib/features/documents/application/document_note_editor.dart`
- `lib/features/documents/data/document_note_json_codec.dart`
- `lib/features/documents/presentation/document_library_page.dart`
- `lib/features/documents/presentation/document_viewer_page.dart`
- `test/features/documents/domain/document_note_test.dart`
- `test/features/documents/application/document_note_editor_test.dart`
- `test/features/documents/data/document_note_json_codec_test.dart`
- `test/features/documents/data/file_store_document_note_repository_test.dart`
- `test/features/documents/presentation/document_library_page_test.dart`
- `docs/decisions/ADR-035-multiple-notes-per-paragraph.md` (new)
- `docs/ARCHITECTURE.md`
- `docs/ROADMAP.md`
- `docs/SECURITY.md`
- `docs/TECH_STACK.md`
- `README.md`

State/handoff documentation commit (follow-up):

- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/handoffs/DOCUMENT-021.md` (new; this file)
- `quick-start-prompt.md`

## Decisions

- Adopted `ADR-035`: identify notes by generated ID; bump notes JSON to `schemaVersion: 2` with version 1 read compatibility; put the edit action on each note card and keep a paragraph-level add action; order overview rows by paragraph order then stored order and key them by note ID.
- Text-range highlights were deferred as a separate future task.

## Tests changed/added

- Domain: `id` equality, blank id rejection, multi-field `copyWith`.
- Editor: `add`/`update`/`remove` by note ID, multiple notes on one paragraph, default ID uniqueness, duplicate ID rejection, id/paragraph/createdAt/order preservation on update, clock skew clamp, missing ID handling, immutability.
- Codec: version 2 round-trip, schema 2/3 behavior (`supportedVersion` 2), v2 missing/blank id, duplicate note IDs, multiple notes per paragraph, v1 decode with `id = paragraphId`, v1 duplicate paragraph and unknown-field strictness.
- Repository: helpers updated to note IDs, version 2 expectations, new round-trip test for several notes on one paragraph.
- Widget (`document_library_page_test.dart`, now 56 tests): updated note tests to per-note card/edit keys and overview note-ID keys; new tests `adds a second note to the same paragraph and keeps both` and `edits or deletes one of several notes on the same paragraph`.

## Validation actually run

- `dart format .` then `dart format --output=none --set-exit-if-changed .`: passed (82 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test -r compact`: passed, 309 tests (300 prior + 9 net new/updated).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 56 tests.
- Note unit test files (`domain`, `application`, `data` codec and repository): passed before the final repository helper fix, then re-checked via the full run.
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 36.4s, total 44.7s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,718,431 bytes).
- No Android device/emulator was attached, so on-device rendering and touch behavior of the multi-note actions were not validated.

## Known limitations / blockers

- Notes files written after a save/edit/delete use `schemaVersion: 2`; older app builds that only read version 1 report an unsupported notes schema.
- Legacy version 1 notes decode with the paragraph ID as note ID and become version 2 on their next write.
- Text-range highlights remain unimplemented.
- The notes overview is still read-only and its sheet still shows a snapshot from open time.
- No on-device runtime validation yet.
- Remote CI run status through `d2d4384` has not been verified.

## Documentation and state updated

- `docs/decisions/ADR-035-multiple-notes-per-paragraph.md` (new), `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `docs/TECH_STACK.md`, `README.md`.
- All `agent-system/state/*` files and `quick-start-prompt.md`.

## Remaining work within this task

- None for `DOCUMENT-021`. Feature commit `d2d4384` and the state/handoff follow-up commit were pushed to `origin/main` with explicit user authorization.

## Suggested next task (not authorized)

- `DOCUMENT-022` (text-range highlights in the viewer), `EDITOR-001` (content editor prototype), or `STORAGE-004` (database adapter/SAF import/export). Await explicit user authorization.

**Required final state: STOPPED — waiting for user instruction.**
