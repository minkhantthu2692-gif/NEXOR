# Security and Privacy

- Initial user data remains local to the device.
- No analytics telemetry or cloud sync unless separately authorized.
- API keys are secrets: use Android Keystore-backed secure storage; mask in UI; never log; never include in crash reports. Never store secrets in the `KeyValueStore` / `shared_preferences` adapter, which is unencrypted app-private storage.
- Treat imported files as untrusted input. Validate size, type signatures, parser errors, and decompression limits. The canonical document JSON codec (DOCUMENT-001) strictly validates types, required/unknown fields, UTC timestamps, and cross-entity invariants, but it does not yet enforce payload-size limits, decompression limits, or streaming; those checks belong at future import/persistence boundaries. The document repository (DOCUMENT-002) wraps malformed UTF-8/JSON and filename/embedded-ID mismatches in typed storage errors and propagates unsupported-schema errors, but still reads whole files and documents into memory with no size cap. The pure-Dart `DocumentLibraryController` (DOCUMENT-003) keeps the loaded document list in memory, surfaces typed failures, and is not wired to UI or runtime yet; it changes no file-access or persistence boundary.
- Avoid path traversal and unsafe temporary-file handling. `StoragePath` rejects absolute/traversal segments before adapters run; `FileSystemFileStore` resolves paths beneath the app-private root, does not follow symlinks for type checks/listings, and stages writes in `<root>/.nexor-tmp/` before atomic replacement. The document repository encodes IDs as lowercase hex file names under `documents/` (non-blank valid Unicode IDs up to 120 UTF-8 bytes), so ID characters cannot escape the directory or collide by case, and listing ignores unrelated/invalid names while failing on corrupt matched files. Files are app-private but unencrypted; do not store secrets there. Android auto-backup may include app-private files by default.
- Preserve original imports and use managed working copies.
- Apply least-privilege Android permissions and prefer Storage Access Framework.
- Backup archives must avoid leaking credentials; make inclusion/exclusion behavior explicit.
- AI requests send user-selected content to the configured provider. Clearly disclose this at the point of use and require user action.
- Do not send document content to AI automatically.
