# Suggested Next Actions (Not Authorized)

1. `DOCUMENT-004` — Deliver a Material 3 document library on the Home destination backed by local persistence: wire `FileStoreDocumentRepository(FileSystemFileStore())` and `DocumentLibraryController` into the app composition root (`lib/main.dart` / `NexorApp`), load at startup, and render loading/error/empty/list states over the controller; no create/delete UI, editor, import/export, or cloud sync.

This is a suggestion only. No agent may begin it without a separate user instruction.
