# ADR-015: Document repository contract and FileStore-backed local persistence

- Status: Accepted
- Date: 2026-12-24
- Related task: DOCUMENT-002

## Context

DOCUMENT-001 delivered the pure-Dart canonical document model and strict JSON codec, and STORAGE-003 delivered an app-private `FileSystemFileStore`, but no feature consumed either. Document workflows need a storage-independent contract for creating, reading, updating, deleting, and listing canonical documents, plus a local implementation that uses the existing storage and codec without introducing a database package, UI, or import/export engine. DOCUMENT-002 authorized that contract, its `FileStore`-backed implementation, typed errors, and tests.

## Decision

- Define `DocumentRepository` in `lib/features/documents/domain/document_repository.dart` as a pure-Dart contract:
  - `Future<void> create(Document document)`
  - `Future<Document> read(String id)`
  - `Future<void> update(Document document)`
  - `Future<void> delete(String id)`
  - `Future<List<Document>> list()` returning documents sorted by ID as an unmodifiable list.
- Extend the existing sealed `DocumentException` hierarchy in `lib/features/documents/domain/document_exceptions.dart` with:
  - `InvalidDocumentIdException(documentId, reason)`
  - `DocumentNotFoundException(documentId)`
  - `DocumentAlreadyExistsException(documentId)`
  - `DocumentStorageException(operation, {documentId, cause})`
- Implement `FileStoreDocumentRepository` in `lib/features/documents/data/file_store_document_repository.dart` over `FileStore` and `DocumentJsonCodec` (default `const DocumentJsonCodec()`, injectable for construction; no storage type leaks into the domain contract).
- Store each document as UTF-8 JSON under `documents/doc-<lowercase hex of UTF-8 id>.json`:
  - IDs must be non-blank, round-trip through UTF-8, and be at most 120 UTF-8 bytes (`doc-` + 240 hex characters + `.json` = 249 characters, within common 255-character filename limits).
  - Hex encoding allows arbitrary ID characters, including `/`, `\`, `.`, whitespace, Unicode, newlines, and NUL, without path traversal, separator, reserved-name, or case-insensitive collision concerns. IDs such as `A` and `a` map to distinct files.
  - Listing considers only file names matching `^doc-((?:[0-9a-f]{2})+)\.json$` whose hex decodes to valid UTF-8 and a non-blank ID of at most 120 bytes. Other files, nested descendants, uppercase-hex names, malformed UTF-8 names, and over-long names are ignored.
- Operation semantics:
  - `create` fails with `DocumentAlreadyExistsException` when the target file exists and leaves existing content unchanged.
  - `update` fails with `DocumentNotFoundException` when the target file is missing; it never creates a document implicitly.
  - `read` and `delete` map a missing target to `DocumentNotFoundException`. `delete` does not soft-delete.
  - `list` returns an empty list when the `documents` directory is absent, reads and decodes every matching file, sorts by `Document.id`, and returns an unmodifiable list. Corrupt matched files fail the list operation rather than being skipped.
  - IDs are validated before storage access, so invalid IDs never touch the store. `Document` construction still owns model invariants; the repository validates storage-specific ID constraints.
- Error mapping:
  - Underlying `StorageException`s are wrapped in `DocumentStorageException` with the repository operation (`create`, `read`, `update`, `delete`, or `list`) and document ID when known.
  - A missing file during `list`/decode is wrapped as `DocumentStorageException` for `list` rather than reported as `DocumentNotFoundException`.
  - Malformed UTF-8, malformed JSON, invalid document payloads, and payloads whose embedded `document.id` does not match the filename ID are wrapped in `DocumentStorageException` with the expected document ID and the underlying error as `cause`.
  - `UnsupportedDocumentSchemaException` propagates unchanged from `read` and `list` so callers can distinguish newer-schema data from corruption.
  - Canonical JSON is written with `DocumentJsonCodec.encode`, preserving schema versioning; storage bytes are UTF-8.
- Concurrency is advisory: `create` and `update` use `FileStore.exists` followed by `FileStore.writeBytes` because `FileStore` has no create-if-absent or compare-and-swap primitive. Concurrent writers/processes can race between the check and the write; single-writer/app-process assumptions apply until a future adapter supplies atomic conditional writes.
- Non-goals for DOCUMENT-002: UI, app-root/composition wiring, runtime wiring of `FileSystemFileStore` into `NexorApp`/`main.dart`, migrations, database/indexing/search, metadata summaries, soft delete/trash, backup/restore, quota/eviction, payload-size limits/decompression protection, locking, import/export engines, and new dependencies. `FileSystemFileStore` is exercised as the real storage adapter in repository tests but is not yet a runtime app dependency injection.

## Rationale

A small repository contract keeps application and presentation code independent of file paths and storage adapters while allowing a future database-backed adapter to be introduced behind the same interface. Using one JSON file per document reuses the accepted canonical codec and existing atomic-replacement `FileStore` behavior without admitting SQLite/Drift or an index package prematurely. Hex-encoded filenames make user/document IDs safe for every supported filesystem without imposing hidden ID restrictions or leaking IDs into directory paths. Failing `list` on corrupt matched files avoids silently hiding damaged user data and mirrors the strict codec behavior from DOCUMENT-001. Keeping schema-unsupported errors distinct from corruption preserves actionable recovery signals.

## Consequences

- The documents feature now has domain, data, and test coverage for local CRUD/list persistence; it still has no application controller, UI, runtime composition root, or import/export engine.
- `list` scans the `documents` directory and fully decodes every matched document; there is no index, summary metadata, pagination, or lazy loading. Performance and memory use on large libraries/documents are unmeasured.
- Files in `documents/` are app-private but unencrypted via `FileSystemFileStore`; secrets remain out of scope. Android auto-backup may include them by default.
- Filenames are deterministic from document IDs, so renaming a document ID requires an explicit future operation; changing embedded `id` without moving the file causes mismatch errors on read/list.
- Future adapters (for example SQLite/Drift) can implement `DocumentRepository` without changing domain contracts, but must preserve the same typed error semantics. If atomic create/update semantics become required, extend the storage contract or add an adapter-specific conditional-write capability.
- Invalid IDs are rejected before storage access; a future task changing the 120-byte limit must consider existing filenames and migration/compatibility.
- No runtime dependency, app wiring, Android build change, or UI behavior is introduced by DOCUMENT-002.

## Validation notes

- `dart format --output=none --set-exit-if-changed .` passed (56 files, 0 changed).
- `flutter analyze` passed with no issues.
- `flutter test test/features/documents/data/file_store_document_repository_test.dart -r expanded` passed (29 tests).
- `flutter test -r expanded` passed (172 tests: 143 existing + 29 new repository tests).
- Not run: `flutter build apk --debug`, device/emulator tests, or runtime UI behavior (no Android/platform/runtime files changed; the earlier STORAGE-003 debug build failure on Maven Central remains an environment limitation). The integration tests use the real `FileSystemFileStore` against temporary directories on the host.
