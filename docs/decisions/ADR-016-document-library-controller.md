# ADR-016: Pure-Dart document library controller

- Status: Accepted
- Date: 2026-12-25
- Related task: DOCUMENT-003

## Context

DOCUMENT-002 delivered the pure-Dart `DocumentRepository` contract and `FileStoreDocumentRepository` local persistence, but no application-layer state existed between the repository and a future library UI. Opening the document library, refreshing it, reading one document, and creating/saving/deleting documents need explicit in-memory state, listener notifications, typed failure handling, and serialized mutations. DOCUMENT-003 authorized a pure-Dart document library controller with unit tests but no UI, import/export engine, or runtime app wiring.

## Decision

- Add `lib/features/documents/application/document_library_controller.dart` (pure Dart; no Flutter, widget, or platform imports) defining:
  - `DocumentLibraryListener = void Function()`;
  - `DocumentLibraryStatus` with `loading`, `ready`, and `error`;
  - `DocumentLibraryController(DocumentRepository)` with listener add/remove, `dispose`, and read-only getters `documents`, `status`, `loadError`, `operationError`, and `isMutating`.
- Extend the sealed `DocumentException` hierarchy in `lib/features/documents/domain/document_exceptions.dart` with `DocumentOperationException(message)` for unexpected controller-level failures (mirroring `SettingsOperationException`).
- Initial state: `status == loading`, empty unmodifiable `documents`, no errors, and `isMutating == false`. Loaded documents are stored as an unmodifiable list sorted by `Document.id`.
- `load()` and `refresh()` share one re-list path:
  - They are ignored while disposed or while a mutation is in flight.
  - They set `status` to `loading`, clear `loadError` and `operationError`, and notify listeners.
  - On success, documents become a sorted unmodifiable copy, `status` becomes `ready`, and listeners are notified.
  - On `DocumentException`, the error is stored in `loadError`, `status` becomes `error`, and the last successfully loaded documents are retained. Other failures become a `DocumentOperationException` with a generic message.
  - A load generation token ignores results from superseded loads so an older response cannot overwrite a newer one.
- `loadDocument(String id)` reads a fresh document through `DocumentRepository.read` without changing `documents` or `status`, and does not require a loaded library. It returns the document on success or `null` after storing a typed failure (or a wrapped `DocumentOperationException`) in `operationError`. Starting a read clears a previous `operationError` and notifies only when an error was cleared.
- `create`, `save`, and `delete` mutate through the repository:
  - They require a non-disposed controller, a ready library, and no other mutation in flight; otherwise they return `false` without calling the repository.
  - They clear a previous `operationError`, set `isMutating`, and notify while pending.
  - On success, `create`/`save` upsert the document by ID and `delete` removes the matching ID from the sorted library list, then they return `true`.
  - On `DocumentException`, the library list is left unchanged, `operationError` stores the typed failure, and they return `false`. Unexpected failures are wrapped as `DocumentOperationException` with operation-specific messages.
  - `isMutating` resets and listeners are notified on completion. Results are not applied and no notifications are emitted if the controller was disposed while awaiting the repository.
- Non-goals for DOCUMENT-003: Material 3 library UI, `NexorApp`/`main.dart` wiring, runtime composition of `FileStoreDocumentRepository`/`FileSystemFileStore`, import/export engines, search/sorting controls, pagination, optimistic edits/rollback beyond not applying failed repository results, soft delete/trash, database/index/migrations, payload limits, new dependencies, and cross-controller or cross-process concurrency.

## Rationale

A small pure-Dart controller follows the `SettingsController` precedent rather than admitting a state-management or dependency-injection package before UI requirements justify one. Keeping load and mutation rules explicit prevents failed repository operations from corrupting the in-memory library while still retaining the last loaded list through a failed refresh. Generation and busy guards protect the in-memory view from stale or overlapping operations within one controller instance. Typed errors remain inspectable by future presentation layers without Flutter coupling.

## Consequences

- `lib/features/documents/` now has domain, data, and application slices; presentation and runtime wiring remain absent.
- The sealed `DocumentException` hierarchy gains `DocumentOperationException`; future exhaustive switches over `DocumentException` must handle it (none exist currently).
- The controller keeps the full loaded document list in memory; this matches the repository's whole-list `list()` behavior and is not intended for large libraries without a future metadata/index optimization.
- Failed refreshes retain stale documents alongside `status == error`; UI must present error and stale-data semantics deliberately.
- Concurrency control is scoped to a single controller instance; it does not add atomicity or locking to repository writes.
- No runtime dependency, app wiring, Android build change, or UI behavior is introduced by DOCUMENT-003.

## Validation notes

- `dart format --output=none --set-exit-if-changed .` passed (no files changed).
- `flutter analyze` passed with no issues.
- `flutter test test/features/documents/application/document_library_controller_test.dart -r expanded` passed (22 tests).
- `flutter test -r expanded` passed (194 tests: 172 existing + 22 new controller tests).
- Not run: `flutter build apk --debug`, device/emulator tests, or runtime UI behavior (no Android/platform/runtime files changed; the previously documented debug-build network/Maven limitation remains).
