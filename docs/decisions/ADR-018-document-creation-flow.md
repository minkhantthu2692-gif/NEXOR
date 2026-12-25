# ADR-018: Local document creation flow from the Home library

- Status: Accepted
- Date: 2026-12-25
- Related task: DOCUMENT-005

## Context

DOCUMENT-004 delivered a read-only document library on the Home destination. Users could see locally stored documents but could not create one from the app, and `DocumentLibraryController.create` was not exercised by any UI. The canonical model requires non-blank IDs, metadata timestamps in UTC, created provenance without source metadata, and at least one section, so a creation flow must produce a valid initial document rather than an unvalidated placeholder.

## Decision

- Add pure-Dart `NewDocumentFactory` in `lib/features/documents/application/new_document_factory.dart`:
  - trims the supplied title, rejects a blank result with `InvalidDocumentException`, and normalizes the clock to UTC;
  - builds a `Document` with `DocumentProvenance(source: DocumentSourceType.created)`, no authors or pages, matching `createdAt`/`updatedAt`, and one initial `section-1` with an empty block list;
  - generates default IDs as `doc-<UTC microseconds in base 36>-<16 random bytes as hex>` using `Random.secure()`, staying far below the repository's 120-byte ID limit;
  - accepts optional clock and ID-generator functions for deterministic unit tests.
- Add a Material 3 `NewDocumentDialog` (`lib/features/documents/presentation/new_document_dialog.dart`) opened by `showNewDocumentDialog`:
  - `AlertDialog` with an autofocused `TextFormField` labelled "Title", sentence capitalization, done keyboard action, and validation message "Enter a title" for blank input;
  - Cancel closes without a result; Create (or submitting the field) returns the trimmed title.
- Update `DocumentLibraryPage`:
  - show a Material 3 extended FAB labelled "New document" with an add icon only when the controller is `ready` (both empty and populated libraries); hide it during loading and in error/stale-error states where the controller refuses mutations;
  - disable the FAB and show "Creating…" while `controller.isMutating` is true;
  - inject an optional `NewDocumentFactory` (defaulting to a new instance) so tests can control identity and time;
  - create the document after the title prompt and call `DocumentLibraryController.create`; the controller's post-success upsert and notification update the visible library, so no extra `refresh()` call is made;
  - show a success SnackBar `Created "<title>"`; on failure show typed, non-destructive SnackBar guidance and leave the library unchanged;
  - retain the existing error/stale states and avoid destructive recovery; increase empty/list bottom padding so the FAB does not obscure content.
- No new dependency, schema/codec change, repository contract change, platform/Kotlin change, or file-format change was made.

## Rationale

Keeping document construction in a pure-Dart factory preserves the domain/application/presentation separation and makes ID, timestamp, provenance, and empty-section rules testable without widgets. The default generator avoids adding a UUID dependency for a local-only identifier that the repository already protects against filename traversal. Collecting only a title keeps the task independently testable and avoids inventing editor behavior; the empty section is a valid starting point for a future editor. Relying on the controller's existing post-create upsert is more reliable than issuing a second list operation that could fail after a successful write. Hiding creation in error states matches the controller contract, which requires `ready` for mutations.

## Consequences

- New documents are persisted as normal canonical JSON with `source: created`, no authors/pages/blocks, and a generated ID. They appear immediately in the sorted Home library with the "Created" provenance label and a localized updated date.
- The dialog returns before persistence completes; the FAB reports in-flight state through the controller. Success/failure feedback is a transient SnackBar, while `DocumentLibraryController.operationError` remains available until the next operation. There is no inline retry action for a failed creation.
- A title is trimmed before storage. Titles have no explicit length limit beyond the existing document model/codec behavior; the generated ID is independent of the title.
- Creation is unavailable while the library is loading or in a load-error/stale-error state. A refresh starting after the dialog opens can cause the save to return `false`, which surfaces the generic non-destructive retry message.
- The library now supports list + create only. Opening, reading, editing, renaming, deleting, importing, and exporting documents remain unimplemented; the created document's empty section has no block editor UI.
- `DocumentLibraryController.loadDocument`, `save`, and `delete` remain unexercised by the UI.

## Validation notes

- `dart format --output=none --set-exit-if-changed .` passed (0 changed).
- `flutter analyze` passed: No issues found.
- `flutter test -r expanded` passed: 215 tests (194 prior + 12 from DOCUMENT-004 + 4 factory unit tests + 4 page widget tests + 1 app integration test).
- `flutter build apk --debug --target-platform android-arm64` passed in 15.3s, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,424,587 bytes).
- No Android device/emulator was attached, so installation and on-device runtime behavior were not executed; remote CI was not verified from this environment.
- DOCUMENT-004 was committed and pushed as `ac396b0` with separate user authorization before this task began.
