# ADR-009: Storage and file-access contract baseline

- Status: Accepted
- Date: 2026-12-24
- Related task: STORAGE-001

## Decision

- Storage contracts live in pure Dart under `lib/core/storage/` with no Flutter or Android imports:
  - `KeyValueStore`: async string key/value operations (`read`, `write`, `delete`, `clear`, `keys`) for settings and small metadata; callers own typed/JSON encoding.
  - `FileStore`: app-managed binary storage using chunked `Stream<List<int>>` reads/writes, plus `exists`, `delete`, `list`, and `readBytes`/`writeBytes` extensions.
  - `StoragePath`: validated relative forward-slash value object rejecting absolute paths, `.`/`..`, empty segments, backslashes, and NUL bytes.
- Typed failures live in `lib/core/errors/storage_exceptions.dart` (`StorageException` sealed base, `InvalidStoragePathException`, `StorageNotFoundException`).
- `FileStore.write` must preserve existing data if the input stream fails, create missing parents, and replace files on success; reads/deletes of missing files throw `StorageNotFoundException`; `list` returns sorted immediate-child file names only.
- `KeyValueStore.delete` is idempotent; `FileStore.delete` is strict. Secrets must never be stored in `KeyValueStore`.
- In-memory test doubles live under `lib/core/storage/testing/` (`InMemoryFileStore`, `InMemoryKeyValueStore`) and are explicitly not production persistence.
- No database, preferences, SAF, or file-system package is adopted in this task.

## Rationale

Phase 2 needs stable boundaries before choosing a persistence package. Streaming avoids forcing large documents into memory, while a validated path type blocks traversal at the contract boundary. Typed errors let adapters report failures honestly instead of returning silent nulls. In-memory doubles let domain/application tasks be tested without platform setup or dependencies.

## Consequences

- Concrete adapters (SQLite/Drift, SharedPreferences/DataStore, Android SAF/file system, Keystore-backed secure storage) will implement these interfaces after task-specific dependency review.
- Future cloud adapters can implement the same contracts without changing callers.
- Large document reads/writes should use stream methods; `readBytes`/`writeBytes` are for bounded payloads.
- Key/value values are strings; settings repositories are responsible for schema and JSON/typed serialization.
