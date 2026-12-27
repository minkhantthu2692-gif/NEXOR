# ADR-040: Add and remove paragraphs in the content editor

- Status: Accepted
- Date: 2026-12-26
- Related task: EDITOR-005
- Amends: ADR-038 (paragraph add/remove was previously a non-goal)

## Context

`EDITOR-001` introduced the canonical content editor for paragraph text and start/center/end alignment (`ADR-038`). Paragraph add/remove was explicitly excluded, so documents created with no paragraphs showed a non-actionable `No paragraphs to edit` state and existing documents could not grow or shrink in the editor.

The user explicitly authorized `EDITOR-005` — add/delete paragraphs in the document editor. The canonical document JSON (`schemaVersion: 2`) already encodes sections as arrays of blocks and paragraphs with a `runs` list that may be empty, so the workflow needs no schema bump or codec change. The task still had to preserve existing text, alignment, notes, highlights, provenance, pages, and section structure (including emptied sections).

## Decision

- Extend the pure-Dart `DocumentContentEditor`:
  - Add `typedef DocumentParagraphIdGenerator = String Function(DateTime timestamp);` and an optional injectable `idGenerator` constructor parameter. The default generates `paragraph-<base36 microseconds>-<32 hex characters>` using a secure random source.
  - Add `Document addParagraph(Document document, {required String sectionId})`. It validates that `sectionId` is non-blank and exists, creates an empty `ParagraphBlock` with `runs: []`, default start alignment, and no page ID, appends it to the end of the target section, rejects blank or duplicate generated block IDs, preserves all other blocks, sections (including empty sections), pages, provenance, and metadata except UTC `updatedAt`, and uses the same clock timestamp for the generated ID and `updatedAt`.
  - Add `Document removeParagraph(Document document, {required String paragraphId})`. It validates that `paragraphId` is non-blank and matches a paragraph, removes only that paragraph from its section, preserves an emptied section and all other document data, and updates `updatedAt`.
  - Both commands return a new immutable document and throw `InvalidDocumentException` for invalid input.
- Extend `DocumentEditorPage`:
  - Keep the existing local working copy. Add and delete actions apply through `DocumentContentEditor` locally; a structural dirty flag enables the save action even when no text field changed. Save applies pending text/alignment edits after pending structural edits and uses the existing `DocumentLibraryController.save` path. Failed saves retain pending structure and edits; successful saves reset the saved baselines.
  - Render a per-section `OutlinedButton.icon` labeled `Add paragraph` (key `document-editor-add-paragraph-<sectionId>`). Titled empty sections render their heading plus this action. A completely untitled, empty document renders the existing actionable empty-state card with a `FilledButton.icon` labeled `Add paragraph` that targets the first section.
  - Render a `Delete paragraph` `IconButton` (key `document-editor-delete-paragraph-<paragraphId>`) in each paragraph action row alongside the existing left-aligned start/center/end alignment selector. Deleting removes the field and disposes its controller.
- Leave `DocumentViewerPage` unchanged. Returning from the editor reloads the document, so added/deleted paragraphs appear after save; an emptied document shows the existing `No content yet` viewer state.
- The canonical document schema remains version 2. Notes, highlights, selection ranges, and other separately stored data remain untouched; deleting a paragraph does not garbage-collect notes or highlights attached to its ID.
- Non-goals: document schema/codec changes, splitting/merging/reordering paragraphs, adding/removing sections or pages, rich formatting, confirmation dialogs, undo/redo, autosave, conflict handling, garbage collection of orphaned notes/highlights, new dependencies, logging, network access, or platform/Kotlin changes.

## Rationale

The existing model and codec already represent an empty paragraph (`runs: []`) and arrays of blocks, so adding and removing paragraphs is a command/UI change rather than a storage migration. Appending to the targeted section preserves document order and gives untitled empty documents a usable first-section target. Applying structural edits to the editor's local working copy keeps the established explicit-save behavior, avoids partial writes, and lets save failures preserve user work. Generating IDs in the application layer keeps them independent of UI keys and file paths.

## Consequences

- Users can start from an empty document and add paragraphs, or remove unwanted paragraphs from a loaded document, then save through the existing canonical repository.
- A document saved after adding and deleting all paragraphs can contain an empty section and empty paragraph list; the editor offers the empty-state add action and the viewer shows `No content yet`.
- Empty paragraphs are preserved in the canonical JSON and editor fields but remain invisible in the viewer until they contain text, consistent with existing paragraph display.
- Deleting a paragraph leaves any separately stored notes, highlights, or highlight ranges keyed to its ID. They are not displayed while the paragraph is absent but remain in their local stores; future cleanup is a separate task.
- No schema bump is required, so existing version 1 and version 2 documents remain readable and no migration layer is added.
- No new dependencies, permissions, network access, logging, or Kotlin/platform code are added.

## Validation notes

See `agent-system/handoffs/EDITOR-005.md` for the commands actually run and their results.
