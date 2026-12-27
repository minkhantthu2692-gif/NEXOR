# ADR-038: Minimal paragraph text editor and alignment

- Status: Accepted (amended by ADR-040: adding and removing paragraphs was later authorized under EDITOR-005)
- Date: 2026-12-26
- Related task: EDITOR-001

## Context

The project had a read-only paragraph viewer with navigation, search, notes, and highlights, but no content editor. `TASK_PROTOCOL.md` sized `EDITOR-001` as "paragraph alignment only", while the task queue described "initial document content editor prototype". The user explicitly authorized `EDITOR-001` with the scope **text editing + alignment** and chose to store alignment in the **canonical document JSON** with a schema version bump.

The canonical model v1 had no paragraph style or layout fields, and `DocumentJsonCodec` rejected unknown fields and any schema version other than `1`. Adding paragraph alignment therefore needed an explicit schema decision and a read path for existing v1 documents. The task still had to stay small: one paragraph text field and one alignment control per paragraph, saved through the existing `DocumentLibraryController.save` path.

## Decision

- Extend the canonical domain model with `ParagraphAlignment` (`start`, `center`, `end`) and an `alignment` field on `ParagraphBlock` that defaults to `start`. Previous paragraphs therefore keep their behavior and v1 documents decode without alignment as `start`.
- `DocumentJsonCodec.currentSchemaVersion` becomes `2`. Encoding writes `schemaVersion: 2` and omits `alignment` when it is `start` (consistent with omitting other default/absent optional fields). Decoding accepts `schemaVersion: 1` (no `alignment` field allowed; reads as `start`) and `schemaVersion: 2` (optional `alignment` string or null; unknown values and wrong types throw `InvalidDocumentException`). Other versions throw `UnsupportedDocumentSchemaException` with `supportedVersion: 2` before field checks.
- Add pure-Dart `DocumentContentEditor` with injectable clock:
  - `updateParagraphText(document, {paragraphId, text})` replaces that paragraph's runs with one `TextRun`, or an empty runs list for empty text. Other paragraphs, blocks, sections, pages, provenance, and metadata fields stay unchanged; `updatedAt` is set to the clock's UTC time. Previous run splits in an edited paragraph merge into one run; untouched paragraphs keep their runs.
  - `updateParagraphAlignment(document, {paragraphId, alignment})` sets the alignment on one paragraph and updates `updatedAt`.
  - Blank or unknown paragraph IDs throw `InvalidDocumentException`.
- Add `DocumentEditorPage` (Material 3, `lib/features/documents/presentation/`): loads through `DocumentLibraryController.loadDocument`; shows loading, typed error with Retry, and an empty state when the document has no paragraphs. Each existing `ParagraphBlock` gets a multiline `TextField` prefilled with its joined runs and a `SegmentedButton<ParagraphAlignment>` with start/center/end icons and tooltips. The editor text alignment follows the selected alignment. The app-bar save action is disabled until there are changes, the library is ready, and no save is in progress; saving applies changes with `DocumentContentEditor`, calls `DocumentLibraryController.save`, shows a progress indicator while saving, `Changes saved` on success, and typed non-secret SnackBar guidance on failure while keeping edits in place. Successful saves update the editor's baseline so the save action disables again.
- The viewer gets an `Edit content` app-bar action (edit icon, key `document-viewer-edit-content-button`) when the library is ready. It pushes the editor with a `MaterialPageRoute` and reloads the document after the editor closes, so saved text/alignment appear in the viewer. Viewer paragraph text honors alignment with `TextAlign.start`/`center`/`end`.
- `DocumentLibraryPage` and `DocumentViewerPage` accept an optional `DocumentContentEditor` for deterministic tests. `NexorApp`, router, repositories, and dependencies are unchanged; the editor is not a deep-link route.
- Non-goals: adding/removing/splitting/merging/reordering paragraphs, sections, or pages; editing titles, metadata fields, pages, or provenance; rich-text styles, font family/size, text color, run-level editing, undo/redo, autosave, conflict handling, selection actions, OCR/import/export, migrations, new dependencies, logging, network access, or platform/Kotlin changes.

## Rationale

A paragraph `alignment` on the canonical paragraph block is the smallest durable representation that both the editor and future renderers/exports can use. Bumping the document schema to version 2 with a v1 read path follows the existing notes/highlights codec pattern: existing stored documents keep opening, and future builds that only know v1 will report an unsupported schema instead of silently ignoring alignment. Replacing edited paragraph runs with one run avoids pretending to preserve run-level styling that the model/UI does not yet edit, while untouched paragraphs keep their original runs. Saving through the existing controller keeps validation, list refresh, and typed error handling in one path; reloading the viewer after the editor closes avoids stale document content without adding live-update coordination.

## Consequences

- Document files saved after a content edit use `schemaVersion: 2`. Older app builds that only read version 1 report an unsupported document schema for those files. Version 1 files still load and are upgraded to version 2 on the next document save (for example, a rename or content edit).
- Users can correct paragraph text and set start/center/end alignment for existing paragraphs. Documents created with no paragraphs still show an empty editor state; adding paragraphs is future work.
- Saved highlights with text ranges are stored separately and may become out of bounds after text edits; the viewer already ignores out-of-bounds ranges. Notes stay attached to paragraph IDs.
- Every editor save updates the document's `updatedAt` and refreshes the library card date. Returning from the editor reloads the viewer, which resets viewer-local zoom/search state.
- No new dependencies, network access, permissions, logging, or Kotlin/platform code are added. Original imported files remain untouched by design; only the app-managed canonical document JSON is updated.

## Validation notes

See `agent-system/handoffs/EDITOR-001.md` for the commands actually run and their results.
