# Suggested Next Actions (Not Authorized)

1. `DOCUMENT-008` — Add a minimal local document delete flow: provide a Material 3 delete action (for example, in the viewer app bar), require a destructive confirmation dialog that names the document, call `DocumentLibraryController.delete`, and on success pop the viewer so the library shows the removed document; on failure keep the document and show non-destructive typed guidance. No undo/trash, content editing, rename from cards, import/export, AI, or cloud sync.

This is a suggestion only. No agent may begin it without a separate user instruction.
