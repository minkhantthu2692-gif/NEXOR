# Handoff — EDITOR-005

- Status: implementation, tests, ADR-040, documentation, state updates, and handoff completed locally; **uncommitted and unpushed** — no commit/push authorization was given for this task.
- Agent/tool: opencode (deepseek-v4.1-flash-free)
- Date: 2026-12-26

## Summary

- The user authorized `EDITOR-005` — add/delete paragraphs in the document editor — building on EDITOR-001/ADR-038. No canonical document schema bump was needed: `schemaVersion: 2` already encodes sections as block arrays and paragraphs with an empty `runs` list.
- Extended `DocumentContentEditor` with `typedef DocumentParagraphIdGenerator = String Function(DateTime timestamp);`, an optional injectable `idGenerator`, and `addParagraph`/`removeParagraph` commands:
  - `addParagraph(document, {required String sectionId})` validates that the section ID is non-blank and exists, creates an empty start-aligned `ParagraphBlock` with no page ID, appends it to the target section, rejects blank or duplicate generated IDs, preserves all other blocks/sections/pages/provenance/metadata fields, and updates UTC `updatedAt`. The same edit timestamp is passed to the ID generator; the default ID format is `paragraph-<base36 microseconds>-<32 hex chars>`.
  - `removeParagraph(document, {required String paragraphId})` validates that the paragraph ID is non-blank and matched, removes only the matching paragraph, preserves an emptied section and all other data, and updates UTC `updatedAt`.
  - Both throw `InvalidDocumentException` for invalid input and return new immutable documents.
- Extended `DocumentEditorPage`:
  - Add/delete actions apply to the local working copy through `DocumentContentEditor`; a `_isStructureDirty` flag enables Save for structural changes even when no text changed. Save applies structural edits first and then pending text/alignment updates through the existing `DocumentLibraryController.save` path; failed saves keep pending structure/edits, and successful saves reset saved baselines.
  - Per-section `Add paragraph` `OutlinedButton.icon` keyed by `DocumentEditorPage.addParagraphButtonKey(sectionId)` (`document-editor-add-paragraph-<sectionId>`). Titled empty sections render their heading plus this action. A completely untitled, empty document renders the existing actionable empty-state card with a `FilledButton.icon` `Add paragraph` targeting `document.sections.first`.
  - Per-paragraph `Delete paragraph` `IconButton` keyed by `DocumentEditorPage.deleteParagraphButtonKey(paragraphId)` (`document-editor-delete-paragraph-<paragraphId>`) in the action row alongside the existing alignment selector.
  - Updated the editor subtitle to `Add, edit, or remove paragraphs, then save.` and adjusted alignment selector/action-row layout to keep alignment on the left and delete on the right.
- `DocumentViewerPage` behavior is unchanged; it already reloads after editor close, so saved additions/removals appear in the viewer, and an emptied document shows the existing `No content yet` state.
- Deleting a paragraph does not remove separately stored notes or highlights keyed to its ID (deferred/out of scope).
- No new dependencies, permissions, network access, logging, schema/codec changes, or Kotlin/platform code were added.

## Files changed

- `lib/features/documents/application/document_content_editor.dart`
- `lib/features/documents/presentation/document_editor_page.dart`
- `test/features/documents/application/document_content_editor_test.dart`
- `test/features/documents/presentation/document_library_page_test.dart`
- `docs/decisions/ADR-040-paragraph-add-and-remove.md` (new)
- `docs/decisions/ADR-038-paragraph-editing-and-alignment.md` (status amended by ADR-040)
- `docs/ARCHITECTURE.md`, `docs/DESIGN_SYSTEM.md`, `docs/SECURITY.md`, `docs/TECH_STACK.md`, `docs/ROADMAP.md`, `README.md`
- `agent-system/state/*`, `agent-system/handoffs/EDITOR-005.md`, `quick-start-prompt.md`

## Decisions

- Adopted `ADR-040`, amending `ADR-038`'s paragraph add/remove non-goal. The schema stays at version 2 because the canonical model already supports empty paragraph runs and block arrays.
- Paragraph IDs are generated in the application layer (not the UI or repository), stored only as JSON values, and never used in file paths; tests inject deterministic generators.
- Add/delete use the editor's local working copy with explicit save (rather than immediate persistence), matching existing text/alignment editing and preserving user work on save failure.
- Add appends to the targeted section to preserve order; an untitled empty document targets its first section from the empty card.
- Deleting the last paragraph preserves the empty section in the canonical JSON; the viewer shows its existing empty-content state.

## Tests added

- 8 unit tests in `test/features/documents/application/document_content_editor_test.dart` (file total 16):
  - `addParagraph`: appends an empty paragraph and preserves the rest; adds the first paragraph to an empty section; passes the edit timestamp to the ID generator; generates unique paragraph IDs by default; rejects blank, missing, duplicate, and blank-generated IDs.
  - `removeParagraph`: removes only the chosen paragraph and updates only `updatedAt`; keeps a section when its last paragraph is removed; rejects blank or missing paragraph IDs.
- 4 widget tests in `test/features/documents/presentation/document_library_page_test.dart` (file total 79):
  - shows a section add action when a titled section has no paragraphs;
  - adds a paragraph to an empty document and shows it in the viewer;
  - deletes a paragraph and refreshes the viewer after saving;
  - shows the empty editor after deleting the last paragraph and saves the empty document.

## Validation actually run

- Initial targeted `dart format` on the four changed Dart files: passed (1 file reformatted).
- `dart format --output=none --set-exit-if-changed .`: passed (95 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test test/features/documents/application/document_content_editor_test.dart -r compact`: passed (16 tests: 8 prior + 8 new).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed (79 tests: 75 prior + 4 new).
- `flutter test -r compact`: passed (389 tests: 377 prior + 12 new).
- `flutter build apk --debug --target-platform android-arm64`: passed, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,775,902 bytes).
- No Android device/emulator was attached, so on-device add/delete, touch, keyboard, and save behavior was not validated.

## Known limitations / blockers

- Changes are uncommitted and unpushed; explicit user authorization is required to commit/push.
- No on-device runtime validation yet (no emulator attached).
- Remote CI run status for commits through `8a6003f` has not been verified in this environment.
- Deleting a paragraph leaves separately stored notes/highlights keyed to that paragraph ID in place; they are not displayed while the paragraph is absent, and cleanup is not implemented.
- Empty paragraphs are retained in the canonical document/editor but are not displayed in the viewer until they have text (existing viewer behavior).
- No delete confirmation, undo/redo, paragraph split/merge/reorder, section/page add/remove, or rich-text formatting.
- `DocumentEditorPage` still creates one controller per paragraph and rebuilds/disposes through existing state flow; no performance work was done for very large documents.

## Documentation and state updated

- `docs/decisions/ADR-040-paragraph-add-and-remove.md` (new), `docs/decisions/ADR-038-paragraph-editing-and-alignment.md` (amended status), `docs/ARCHITECTURE.md`, `docs/DESIGN_SYSTEM.md`, `docs/SECURITY.md`, `docs/TECH_STACK.md`, `docs/ROADMAP.md`, `README.md`.
- All `agent-system/state/*` files, `quick-start-prompt.md`, and `agent-system/handoffs/EDITOR-005.md` (this file).

## Remaining work within this task

- None for implementation/documentation. Optional follow-up requires explicit user authorization: review and commit/push the `EDITOR-005` changes.

## Suggested next task (not authorized)

- Ask the user whether to commit/push `EDITOR-005`; otherwise await authorization for `STORAGE-004` (document database adapter or SAF import/export), a new content-editing feature beyond paragraph text/alignment/add-remove (split/merge/reorder, rich formatting, or note/highlight cleanup), or on-device validation.

**Required final state: STOPPED — waiting for user instruction.**
