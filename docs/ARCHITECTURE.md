# Architecture

## Architectural style

Feature-first Clean Architecture with dependency inversion.

```text
lib/
  app/                 # app bootstrap, routing, app-level composition
  core/                # shared primitives, errors, logging, utilities
  design_system/       # Material tokens, themes, reusable Material widgets
  features/
    dashboard/
      presentation/
      application/
      domain/
      data/
    documents/
    reader/
    editor/
    extraction/
    scanner/
    assistant/
    translator/
    settings/
  platform/             # platform channel contracts/adapters
```

Shared packages may be extracted under `packages/` only when justified by reuse and independent testing.

## Current implementation status

- `lib/design_system/` is populated with centralized Material 3 tokens and `NexorTheme` (THEME-001): color seed/schemes, spacing, radii, motion, typography, and component themes.
- `lib/app/` contains the app root `NexorApp` (`app.dart`) and the adaptive Material 3 shell (APP-001, APP-002, SETTINGS-002, DOCUMENT-004): `shell/app_shell.dart` (`AppShell`, `AppDestination`; `NavigationBar` below 600px, `NavigationRail` at 600px and wider) and `shell/placeholder_page.dart`. `NexorApp` is a `StatefulWidget` that requires a `SettingsRepository` and a `DocumentRepository`, creates and disposes a `SettingsController` and a `DocumentLibraryController`, starts both loads on startup, and maps the persisted `AppThemeMode` to `MaterialApp.themeMode`. `AppShell` renders `DocumentLibraryPage` on the Home destination (with a "Refresh documents" app-bar action) and `SettingsPage` on Settings; Projects and Scanner remain placeholders. The document viewer (DOCUMENT-006) with local title rename (DOCUMENT-007), deletion (DOCUMENT-008), titled-section contents navigation (DOCUMENT-009) with current-section indication (DOCUMENT-013), an app-bar current-section reading indicator (DOCUMENT-014), and in-document paragraph search with occurrence-level match counts/navigation and highlighting (DOCUMENT-010 through DOCUMENT-012) is pushed above the shell with `MaterialPageRoute` rather than being a shell destination.
- `lib/main.dart` is a small composition root that builds `KeyValueSettingsRepository(SharedPreferencesKeyValueStore())` and `FileStoreDocumentRepository(FileSystemFileStore())` and passes both to `NexorApp`.
- `lib/core/` contains the pure-Dart storage and file-access contract baseline (STORAGE-001): `core/storage/` (`FileStore`, `KeyValueStore`, `StoragePath`), typed `core/errors/storage_exceptions.dart`, and in-memory test doubles under `core/storage/testing/`.
- `lib/features/settings/` contains the settings feature module: pure-Dart domain model (`AppSettings`, `AppThemeMode`), repository contract and typed errors under `domain/` (SETTINGS-001); the schema-versioned JSON repository over `KeyValueStore` under `data/` (SETTINGS-001); a pure-Dart `SettingsController` under `application/` (SETTINGS-002); and the Material 3 `SettingsPage` under `presentation/` (SETTINGS-002).
- `lib/features/documents/` contains the pure-Dart canonical document model v1 core and strict JSON codec (DOCUMENT-001; ADR-014), local document persistence (DOCUMENT-002; ADR-015), a pure-Dart document library controller (DOCUMENT-003; ADR-016), the Material 3 document library presentation and runtime wiring (DOCUMENT-004; ADR-017), the local document creation flow (DOCUMENT-005; ADR-018), the paragraph document viewer (DOCUMENT-006; ADR-019), local title rename from the viewer (DOCUMENT-007; ADR-020), local document deletion from the viewer (DOCUMENT-008; ADR-021), titled-section table-of-contents navigation in the viewer (DOCUMENT-009; ADR-022), minimal in-document paragraph search in the viewer (DOCUMENT-010; ADR-023), read-only matched-text highlighting for paragraph search (DOCUMENT-011; ADR-024), and occurrence-level match counts/navigation for paragraph search (DOCUMENT-012; ADR-025), plus current-section indication in the titled-section contents sheet (DOCUMENT-013; ADR-026), plus a current-section app-bar reading indicator (DOCUMENT-014; ADR-027): immutable entities and value objects under `domain/` (`Document`, `DocumentMetadata`, `DocumentProvenance`, `DocumentPage`, `DocumentSection`, sealed `DocumentBlock`/`ParagraphBlock`, `TextRun`), typed `DocumentException`s, invariant validation, deep equality, unmodifiable collections, and `DocumentRepository`; `data/document_json_codec.dart` provides schema-versioned JSON (`DocumentJsonCodec.currentSchemaVersion == 1`) with strict field/type/invariant validation; `data/file_store_document_repository.dart` implements CRUD/list persistence over `FileStore` with hex-encoded per-document JSON files and typed errors; `application/document_library_controller.dart` owns library load/refresh/read/create/save/delete state with typed failures; `application/new_document_factory.dart` builds validated created-provenance documents with generated IDs and one empty section; `application/document_renamer.dart` trims a new title and updates metadata/UTC `updatedAt` while preserving all other document data; `presentation/document_library_page.dart` renders loading, error, empty, list, and stale-refresh states on Home with a Material 3 "New document" extended FAB and cards that open the viewer; `presentation/new_document_dialog.dart` collects the creation title; `presentation/rename_document_dialog.dart` collects a prefilled rename title; `presentation/delete_document_dialog.dart` confirms destructive deletion by document title; `presentation/document_viewer_page.dart` loads one document through `DocumentLibraryController.loadDocument`, shows read-only paragraph content, offers title-only rename and confirmed delete actions through `DocumentLibraryController.save`/`delete`, and provides a Material 3 contents bottom sheet that scrolls to titled visible sections and marks the current section with Material 3 selected styling and semantics, shows the current section title in the app bar (falling back to "Document" without titled sections or outside the ready state), plus minimal in-document paragraph search with occurrence-level counts/navigation and matched-text highlighting; `presentation/document_source_display.dart` holds shared provenance labels/icons. It has no content editor, full reader beyond paragraph display, import/export engine, or cloud sync yet.
- `lib/platform/storage/shared_preferences_key_value_store.dart` implements `KeyValueStore` over `SharedPreferencesAsync` from the admitted `shared_preferences` plugin (STORAGE-002), lazily constructed on first use; on Android this uses the plugin's DataStore-backed preferences namespace. It is wired as the settings persistence backend by `lib/main.dart`.
- `lib/platform/storage/file_system_file_store.dart` implements `FileStore` over `dart:io` beneath an app-private root from `path_provider`'s `getApplicationSupportDirectory()` (STORAGE-003; ADR-013). `FileStoreDocumentRepository` consumes it in the documents data layer and host integration tests, and `lib/main.dart` wires it into the runtime app through the document repository and library controller (DOCUMENT-004).
- Android platform scaffolding exists under `android/` and is configured to target Android.
- No engine contracts, import/export adapters, or custom Kotlin platform channels exist yet. Application controllers exist for settings (SETTINGS-002) and the document library (DOCUMENT-003); the document library controller is wired to the Home library UI, creation flow, viewer, title rename, deletion, in-viewer contents navigation with current-section indication, current-section app-bar reading indicator, and paragraph search with occurrence-level match counts/navigation and highlighting (DOCUMENT-004 through DOCUMENT-014), while the settings controller drives the Settings UI and theme mode.

### Remaining foundation-level gaps (not yet implemented)

These must be addressed by later explicitly authorized tasks, not assumed done:

1. Navigation is in-shell `StatefulWidget` index state with `IndexedStack` (compact `NavigationBar` / expanded `NavigationRail`), plus a single `MaterialPageRoute` push for the document viewer (DOCUMENT-006/DOCUMENT-007/DOCUMENT-008) with a local Material 3 contents `showModalBottomSheet` inside the viewer (DOCUMENT-009; current-section indication added by DOCUMENT-013; app-bar current-section title added by DOCUMENT-014) and an inline read-only search panel with occurrence-level counts/navigation and match highlighting (DOCUMENT-010 through DOCUMENT-012); no router, deep-linking, or per-destination navigation stacks exist yet.
2. No app-wide state-management, dependency-injection, or error-reporting framework/convention has been chosen. SETTINGS-002 and DOCUMENT-004 use minimal pure-Dart controllers with listeners, constructor injection of repositories into `NexorApp`, and typed error states scoped to their features; `main.dart` manually composes both repositories.
3. The canonical document model v1 core, schema-versioned JSON codec (DOCUMENT-001), file-backed document repository (DOCUMENT-002), document library controller (DOCUMENT-003), Material 3 library with minimal local creation (DOCUMENT-004, DOCUMENT-005), paragraph viewer (DOCUMENT-006), local title rename (DOCUMENT-007), local deletion (DOCUMENT-008), minimal titled-section contents navigation with current-section indication (DOCUMENT-009, DOCUMENT-013), a current-section app-bar reading indicator (DOCUMENT-014), and minimal in-document paragraph search with occurrence-level counts/navigation and match highlighting (DOCUMENT-010 through DOCUMENT-012) exist, but there is no migration layer, content editor, full reader beyond paragraph display with navigation/search, or support yet for tables, images/figures, equations, styles, layout geometry, links, annotations, or extraction confidence/source coordinates.
4. Storage and file-access interfaces exist (STORAGE-001), settings persistence is implemented over `KeyValueStore` (SETTINGS-001), persistent `KeyValueStore` and app-private `FileStore` adapters are implemented (STORAGE-002, STORAGE-003), the key/value adapter and Settings screen are wired into the app root (SETTINGS-002), and the document model/codec, file-backed repository, library controller, Home library with local creation, paragraph viewer, local title rename, local deletion, in-viewer contents navigation with current-section indication, current-section app-bar reading indicator, and paragraph search with occurrence-level match counts/navigation and highlighting are wired into the runtime app (DOCUMENT-001 through DOCUMENT-014); there is still no import/export UI, document database adapter/index, Storage Access Framework import/export, backup/restore, secure-storage adapter, or background-task/AI-provider contract yet.
5. The settings and documents features have application, domain, data, and presentation slices (`lib/features/settings/`, `lib/features/documents/`); the documents presentation slice is a library list with a title-prompt local creation flow and a paragraph viewer with title rename, deletion, a titled-section contents bottom sheet that indicates the current section, an app-bar current-section reading indicator, and a read-only paragraph search panel with occurrence-level counts/navigation and matched-text highlighting. All other features remain unimplemented. Each feature should establish `presentation/`, `application/`, `domain/`, and `data/` only as needed.
6. Native Kotlin integration should be mediated through stable Dart contracts under `lib/platform/` when the first justified platform feature is authorized (custom Kotlin has not been added yet; `lib/platform/storage/` holds Dart adapters over the `shared_preferences` and `path_provider` plugins).
7. Custom Rich Text Editor, extraction/OCR, scanner, translator, and AI capabilities are intentionally unimplemented; the planned layer boundaries above are compatible with them, but no architecture is proven by code yet.

## Layer responsibilities

- Presentation: Flutter widgets, view models/providers, navigation.
- Application: use cases, controllers, and orchestration; keep controllers free of Flutter/widget imports where practical.
- Domain: entities, value objects, business rules, repository/engine contracts.
- Data: local persistence, file adapters, provider adapters, repository implementations.
- Platform: Kotlin/Android integration behind stable Dart contracts.

## Canonical document model

The reader, editor, extraction, and export pipelines must converge on a versioned canonical document model. The eventual model should represent document metadata, pages/sections, text runs, paragraphs, tables/cells, images/figures, equations, styles, layout geometry, links, annotations, and source provenance.

Use schema versioning and migrations. Preserve original source files separately. Keep extraction confidence and source coordinates where available.

### Document model v1 core (DOCUMENT-001; ADR-014)

- Location: pure-Dart domain under `lib/features/documents/domain/` and JSON codec under `lib/features/documents/data/document_json_codec.dart`; no Flutter, Android, package, or storage-adapter imports.
- Entities/value objects: `Document` (non-blank `id`, `DocumentMetadata`, `DocumentProvenance`, `pages`, non-empty `sections`), `DocumentMetadata` (non-blank `title`, non-blank `authors`, UTC `createdAt`/`updatedAt` with `updatedAt >= createdAt`), `DocumentProvenance` (`DocumentSourceType.created|imported|scanned|derived`; `created` forbids source fields; non-created requires UTC `importedAt`; optional plain `sourceFileName` rejecting blank, `.`/`..`, `/`, `\`, and NUL), `DocumentPage` (non-blank `id`, optional non-blank `label`), `DocumentSection` (non-blank `id`, optional non-blank `title`, `blocks`), sealed `DocumentBlock` with `ParagraphBlock` (non-blank `id`, `runs`, optional non-blank `pageId`), and `TextRun` (non-empty `text`; whitespace allowed).
- Document invariants: page IDs, section IDs, and block IDs are unique; block IDs are unique across the whole document; every paragraph `pageId` must reference a declared page. Lists are stored as unmodifiable copies; all objects are immutable with deep value equality/hash codes. Empty runs, empty pages, and multiple sections are allowed; a document still needs at least one section.
- Typed errors in `domain/document_exceptions.dart`: sealed `DocumentException` with `InvalidDocumentException` and `UnsupportedDocumentSchemaException(foundVersion, supportedVersion)`.
- JSON `schemaVersion` is `1` (`DocumentJsonCodec.currentSchemaVersion`). Shape:

```json
{
  "schemaVersion": 1,
  "id": "doc-1",
  "metadata": {
    "title": "Field Notes",
    "authors": ["Ada Lovelace"],
    "createdAt": "2026-12-24T10:30:00.000Z",
    "updatedAt": "2026-12-24T11:45:00.000Z"
  },
  "provenance": {
    "sourceType": "imported",
    "sourceFileName": "field-notes.pdf",
    "importedAt": "2026-12-24T10:29:30.000Z"
  },
  "pages": [{"id": "page-1", "label": "Cover"}],
  "sections": [
    {
      "id": "sec-1",
      "title": "Introduction",
      "blocks": [
        {
          "type": "paragraph",
          "id": "p-1",
          "pageId": "page-1",
          "runs": [{"text": "Hello "}, {"text": "世界"}]
        }
      ]
    }
  ]
}
```

- Encoding omits absent optional fields (`sourceFileName`, `importedAt`, page `label`, section `title`, paragraph `pageId`). Decoding accepts absent or explicit-null optional fields, requires all other fields/arrays, rejects unknown fields at every object level, rejects unsupported block types/source types, validates ISO-8601 UTC timestamps (offsets are normalized to UTC; zone-less timestamps are rejected), and maps malformed JSON/type errors and domain invariant failures to `InvalidDocumentException`. Schema version is checked before v1 field validation so future payloads surface `UnsupportedDocumentSchemaException` rather than unknown-field errors.
- Deferred beyond DOCUMENT-001: additional block types (tables/cells, images/figures, equations), styles, layout/geometry, links, annotations, extraction confidence/source coordinates, migrations, payload-size limits/streaming, editor commands/UI, and import/export engines.

### Document repository and local persistence (DOCUMENT-002; ADR-015)

- Domain contract: `domain/document_repository.dart` defines `DocumentRepository` (`create`, `read`, `update`, `delete`, `list`). It is pure Dart and does not expose paths or storage-adapter types.
- Typed errors added to the sealed `DocumentException` hierarchy: `InvalidDocumentIdException(documentId, reason)`, `DocumentNotFoundException(documentId)`, `DocumentAlreadyExistsException(documentId)`, and `DocumentStorageException(operation, {documentId, cause})`.
- Implementation: `data/file_store_document_repository.dart` (`FileStoreDocumentRepository`) composes a `FileStore` with `DocumentJsonCodec` and stores one UTF-8 canonical JSON file per document at `documents/doc-<lowercase hex of UTF-8 id>.json`.
- ID constraints and safety: IDs must be non-blank, round-trip through UTF-8, and be at most 120 UTF-8 bytes (filename at most 249 characters). Hex encoding safely supports `/`, `\`, `.`, whitespace, Unicode, newlines, and NUL IDs and avoids traversal and case-insensitive collisions. Listing ignores non-matching files, nested descendants, malformed names, names over the limit, and uppercase-hex names.
- Semantics: `create` rejects existing IDs without modifying data; `update` requires an existing file and never upserts; `read`/`delete` map missing files to `DocumentNotFoundException`; `list` returns an absent-directory empty result, decodes every matching file, sorts by `Document.id`, returns an unmodifiable list, and fails on corrupt matched files instead of skipping them. Malformed UTF-8/JSON, invalid payloads, and filename/embedded-ID mismatches are wrapped in `DocumentStorageException` with the expected ID and cause; storage failures are wrapped with the operation (`create`, `read`, `update`, `delete`, `list`); `UnsupportedDocumentSchemaException` propagates unchanged.
- Concurrency and scale limitations: existence checks before write are advisory because `FileStore` has no create-if-absent/compare-and-swap primitive; concurrent writers/processes can race. `list` scans and fully decodes every matched document; there is no index, pagination, payload-size limit, or migration layer. `FileSystemFileStore` and this repository are wired into the runtime app through `lib/main.dart`/`NexorApp` (DOCUMENT-004), which lists the library at startup. Deferred: content editor, full reader beyond DOCUMENT-006's paragraph viewer, import/export, database/index, cross-document search, soft delete/trash, backup/restore, quota/eviction, and new dependencies.

### Document library controller (DOCUMENT-003; ADR-016)

- Location and API: pure-Dart `application/document_library_controller.dart` defines `DocumentLibraryController(DocumentRepository)`, `DocumentLibraryListener`, `DocumentLibraryStatus` (`loading`, `ready`, `error`), listener add/remove, `dispose`, and getters `documents`, `status`, `loadError`, `operationError`, and `isMutating`. It has no Flutter, widget, platform, page, or engine dependency.
- Typed failures: `DocumentOperationException` was added to the sealed `DocumentException` hierarchy for unexpected controller-level/repository failures; typed repository `DocumentException`s are preserved as-is.
- Initial state is `loading` with an empty unmodifiable document list and no errors. `load()` and `refresh()` share a re-list path: notify `loading`, fetch `DocumentRepository.list()`, store a sorted unmodifiable copy as `ready` on success, or store a typed failure in `loadError` as `error` while retaining the last successfully loaded list. Unexpected failures become `DocumentOperationException`. A generation token ignores stale concurrent load results; loads are ignored while disposed or while a mutation is in flight.
- `loadDocument(id)` performs a fresh `DocumentRepository.read` without changing the library list or status and does not require a ready library. It returns `null` and stores the failure in `operationError` when reading fails; starting a new read clears a prior `operationError`. The document viewer (DOCUMENT-006), title-rename flow (DOCUMENT-007), and delete flow (DOCUMENT-008) consume this API.
- `create`, `save`, and `delete` require a ready, non-disposed controller with no other mutation in flight; otherwise they return `false` without calling the repository. They clear a prior `operationError`, set `isMutating`, call repository `create`/`update`/`delete`, and update the sorted in-memory list only after repository success (`create`/`save` upsert by ID; `delete` removes the ID). Typed failures leave the list unchanged, set `operationError`, and return `false`; unexpected failures become `DocumentOperationException`. Results are discarded and listeners are not notified if the controller is disposed while the repository call is pending.
- Deferred: content editor, full reader/editor, import/export UI, library search/sort/pagination, optimistic editing/rollback, soft delete, database/index/migrations, payload limits, and cross-instance concurrency or repository atomicity guarantees. The library presentation, local creation flow, viewer, title-rename flow, and delete flow on Home are delivered by DOCUMENT-004 through DOCUMENT-008 (ADR-017 through ADR-021); in-viewer titled-section contents navigation is delivered by DOCUMENT-009 (ADR-022) with current-section indication by DOCUMENT-013 (ADR-026) and an app-bar reading indicator by DOCUMENT-014 (ADR-027), and in-document paragraph search by DOCUMENT-010 (ADR-023) with match highlighting by DOCUMENT-011 (ADR-024) and occurrence-level counts/navigation by DOCUMENT-012 (ADR-025), all without adding controller APIs.

### Document library presentation and runtime wiring (DOCUMENT-004; ADR-017)

- `lib/app/app.dart`: `NexorApp` requires a `SettingsRepository` and a `DocumentRepository`; it creates and disposes a `DocumentLibraryController` from the injected repository, starts `load()` in `initState`, and passes the controller through `AppShell` to the Home destination. `lib/main.dart` composes `FileStoreDocumentRepository(FileSystemFileStore())` as the production document repository.
- `lib/features/documents/presentation/document_library_page.dart`: Material 3 `DocumentLibraryPage` listening to `DocumentLibraryController` (add/remove listener, controller swap in `didUpdateWidget`) and rendering:
  - loading: centered `CircularProgressIndicator` with "Loading documents…";
  - error without loaded documents: "Couldn't load documents" card with typed-error-specific guidance (newer-schema, storage, or operation failures) and Retry (`controller.load()`);
  - empty: "No documents yet" card;
  - list: "Document library" header with count and a `Card` per document showing a provenance icon and label (Created/Imported/Scanned/Derived), title, authors when present, and a localized "Updated" date (`MaterialLocalizations.formatShortDate`);
  - stale error: a failed refresh keeps the last loaded list visible under an `errorContainer` banner with Retry.
- `lib/app/shell/app_shell.dart`: Home renders `DocumentLibraryPage`; its app-bar action is a working "Refresh documents" button wired to `DocumentLibraryController.refresh()` (replacing the previous no-op Search button). The placeholder `lib/app/shell/home_page.dart` was deleted.
- Library error states offer no reset/delete recovery; only retry/reload is exposed so stored documents are never discarded by the UI.
- Not in scope for DOCUMENT-004 (create was added by DOCUMENT-005; viewer by DOCUMENT-006; title rename by DOCUMENT-007; deletion by DOCUMENT-008): create/delete/open UI at that time, reader, editor, import/export, AI, cloud sync, search/sort/pagination, optimistic mutations, database/index, new dependencies, or platform/Kotlin changes. The library reads all documents into memory via the existing repository/controller contract.

### Local document creation flow (DOCUMENT-005; ADR-018)

- `lib/features/documents/application/new_document_factory.dart`: pure-Dart `NewDocumentFactory` creates a valid `created`-provenance document from a trimmed non-blank title with matching UTC `createdAt`/`updatedAt`, no authors or pages, one empty `section-1`, and a generated `doc-<base36 microseconds>-<32 hex chars>` ID from `Random.secure()`. Clock and ID generator are injectable for tests; blank titles raise `InvalidDocumentException`.
- `lib/features/documents/presentation/new_document_dialog.dart`: Material 3 `AlertDialog` with autofocus "Title" `TextFormField`, "Enter a title" validation for blank input, Cancel, and Create; returns the trimmed title or `null`.
- `DocumentLibraryPage`: accepts an optional `NewDocumentFactory` and shows a Material 3 extended FAB "New document" only when the library is `ready` (empty or populated); the FAB is disabled and labelled "Creating…" while `isMutating`, and hidden during loading/error/stale-error states where mutations are refused. Confirming the dialog builds a document and calls `DocumentLibraryController.create`; the controller's post-success upsert/notify updates the visible library without a separate `refresh()`. Success shows SnackBar `Created "<title>"`; failure shows typed, non-destructive SnackBar guidance and leaves the library unchanged.
- Non-goals for DOCUMENT-005 (viewer was added by DOCUMENT-006; title rename by DOCUMENT-007; deletion by DOCUMENT-008): open/reader/editor, rename/delete/import/export at that time, block editing, AI, cloud sync, schema/codec/repository changes, new dependencies, or platform/Kotlin changes.

### Read-only document viewer (DOCUMENT-006; ADR-019)

- `lib/features/documents/presentation/document_viewer_page.dart`: `DocumentViewerPage(controller, documentId)` is pushed as a full-screen `MaterialPageRoute` from a library card, with its own Material 3 `Scaffold`/`AppBar` titled "Document" and standard back navigation. It calls `DocumentLibraryController.loadDocument(documentId)` in `initState` and on Retry, keeping local loading/ready/error state with a token that discards stale completions and stops after dispose.
- Ready content shows the title, provenance icon/label, localized updated date, authors when present, and each section with a title or paragraphs having non-empty runs. Section titles use `titleMedium`; paragraph text joins `TextRun.text` values in order and uses `bodyLarge` at 1.5 line height. Documents with no visible sections show a "No content yet" card ("This document has no text content yet.").
- Viewer errors are non-destructive and typed (missing document, newer schema, storage read failure, operation failure, generic) with Retry. Error guidance exposes no paths, IDs, content, or destructive actions; viewer content remains read-only and there is no content editor, share/import control, or document-editing text field (the DOCUMENT-010 search panel adds a read-only query field only). Deletion was later added by DOCUMENT-008, titled-section contents navigation by DOCUMENT-009, in-document paragraph search by DOCUMENT-010, search match highlighting by DOCUMENT-011, occurrence-level search counts/navigation by DOCUMENT-012, current-section indication in the contents sheet by DOCUMENT-013, and the current-section app-bar reading indicator by DOCUMENT-014.
- `DocumentLibraryPage`: each card uses `ListTile.onTap` plus a trailing chevron to open the viewer. `loadDocument` does not require a ready library, so retained cards remain openable during a stale-refresh error. Shared provenance label/icon helpers moved to `presentation/document_source_display.dart`.
- Non-goals for DOCUMENT-006 (title rename was added by DOCUMENT-007; deletion by DOCUMENT-008; minimal titled-section table-of-contents jumping by DOCUMENT-009; minimal in-document paragraph search by DOCUMENT-010, search match highlighting by DOCUMENT-011, occurrence-level counts/navigation by DOCUMENT-012, current-section contents indication by DOCUMENT-013, and the current-section app-bar reading indicator by DOCUMENT-014): inline editing, rename/delete, share/export/import, page navigation, annotations, zoom/layout controls, AI, cloud sync, router/deep links, schema/codec/repository/controller changes, new dependencies, or platform/Kotlin changes.

### Local document title rename (DOCUMENT-007; ADR-020)

- `lib/features/documents/application/document_renamer.dart`: pure-Dart `DocumentRenamer` trims the new title, rejects blank titles with `InvalidDocumentException`, and returns a copy with the new title and UTC `updatedAt` from an injectable clock. ID, provenance, authors, pages, sections, and `createdAt` are preserved; domain validation rejects an `updatedAt` earlier than `createdAt`.
- `lib/features/documents/presentation/rename_document_dialog.dart`: Material 3 `RenameDocumentDialog` prefilled with the current title, "Enter a title" validation, Cancel, and Rename; returns the trimmed title or `null`.
- `DocumentViewerPage`: accepts an optional `DocumentRenamer`; when the viewer is ready and `DocumentLibraryController.status == ready`, the app bar shows an edit icon with tooltip "Rename document" (hidden during viewing errors and stale-refresh library states, because `save` requires a ready library). Confirming a changed title calls `DocumentLibraryController.save`; while saving, a small app-bar progress indicator replaces the action and a token discards stale completions. Success updates the viewer's local document and shows SnackBar `Renamed to "<title>"`; the controller's upsert/notify updates the covered library, so back navigation shows the new title and updated date without a separate refresh. Failure leaves the title/stored document unchanged and shows typed, non-secret SnackBar guidance. An unchanged trimmed title closes the prompt without a repository call.
- `DocumentLibraryPage` accepts an optional `DocumentRenamer` and passes it to the viewer for deterministic tests.
- Non-goals: content editing, rename from library cards, batch rename, author/metadata editing, delete/trash, import/export/share, version history, conflict detection, AI, cloud sync, schema/codec/repository/controller changes, new dependencies, or platform/Kotlin changes.

### Local document delete flow (DOCUMENT-008; ADR-021)

- `lib/features/documents/presentation/delete_document_dialog.dart`: Material 3 `DeleteDocumentDialog` with a destructive icon, "Delete document?" title, content naming the document and warning deletion cannot be undone, Cancel, and an error-styled Delete button; returns `true` only when confirmed.
- `DocumentViewerPage`: when the viewer and library are ready, the app bar shows a delete icon (`Icons.delete_outline`, tooltip "Delete document") alongside rename. Delete is hidden during viewer loading/error and stale-refresh library states. Confirming calls `DocumentLibraryController.delete(document.id)`; while pending, an app-bar progress indicator replaces both actions and a token discards stale completions. On success, the controller removes the document from the in-memory library and the viewer pops back to Home, where SnackBar `Deleted "<title>"` confirms the removal. Failure keeps the viewer open, leaves the stored document unchanged, and shows typed, non-secret SnackBar guidance (missing, storage, operation, fallback). Cancel leaves everything unchanged.
- `DocumentLibraryPage` has no delete action itself; deletion is initiated only from the opened viewer. The covered library updates through the controller's delete/notify behavior.
- Non-goals: undo/trash/soft delete, batch deletion, delete from library cards, content editing, rename from library cards, import/export/share, annotations, AI, cloud sync, schema/codec/repository/controller changes, new dependencies, or platform/Kotlin changes.

### In-document table of contents navigation (DOCUMENT-009; ADR-022)

- `DocumentViewerPage`: derives titled visible sections from the same `_visibleSections` filtering used for rendering, preserving document order. Only visible sections with a non-null title appear in the contents menu.
- When the viewer is `ready` and at least one titled visible section exists, the app bar shows a contents icon (`Icons.toc`, tooltip "Table of contents", `contentsButtonKey`). It remains available during a stale-refresh library error because section navigation is read-only; rename/delete stay hidden there because they require a ready library. During viewer loading/error, or while a rename/delete mutation is pending, contents remains hidden (the pending state keeps its existing single progress indicator).
- Tapping contents opens a Material 3 `showModalBottomSheet<String>` with `showDragHandle: true`, a "Contents" header, and a shrink-wrapped `ListView` of keyed `ListTile`s in document order (`Icons.notes_outlined`, title limited to 3 lines). Selecting a row pops the sheet with the section ID; barrier/back/drag dismissal returns `null` and leaves scroll position unchanged.
- On successful document load, the viewer creates one `GlobalKey` per titled visible section and clears/replaces keys on reload or controller/document-ID replacement. After the sheet returns a section ID, `Scrollable.ensureVisible` scrolls the existing `SingleChildScrollView` to that section using `NexorMotion.medium` and `NexorMotion.standard` with top alignment; missing or unmounted keys are ignored.
- Behavior preserved: loading/error/Retry, empty-content card, read-only paragraph rendering, section text/IDs, document loading, title rename, and confirmed deletion. Documents with no titled sections do not show the contents action. No domain/model, codec, repository, controller, platform, or dependency changes.
- Non-goals at DOCUMENT-009 completion (current-section highlighting was later added by DOCUMENT-013; ADR-026): untitled-section contents entries, search/filter within contents, page navigation, zoom/layout controls, annotations, content editing, import/export/share, AI, cloud sync, router/deep links, new dependencies, or platform/Kotlin changes.

### In-document paragraph search (DOCUMENT-010; ADR-023)

- `DocumentViewerPage`: shows an app-bar search icon (`Icons.search`, selected icon `Icons.close`, tooltip "Search document" / "Close search", `searchButtonKey`) when the viewer is `ready` and at least one visible paragraph has non-empty runs. It remains available during stale-library refresh because search is read-only, but is hidden during viewer loading/error, while rename/delete is pending (preserving the existing single progress indicator), and when the document has no visible paragraph text.
- Tapping search toggles a fixed panel above the reading column with a Material 3 `SearchBar` (`searchFieldKey`, hint "Search document", clear icon `searchClearButtonKey` when text exists), a live status row (`searchStatusKey`), and previous/next icon buttons (`searchPreviousButtonKey`, `searchNextButtonKey`). Status text is "Type to search this document" for an empty/whitespace query, "No matches" when nothing matches, or "<current> of <total> match/matches" otherwise. Previous/next are disabled without matches. Empty query/clear resets matches; closing the panel or resetting the viewer clears its state.
- Matching trims the query and performs a case-insensitive lowercase substring check over each visible paragraph's joined `TextRun.text` in document order. At DOCUMENT-010 completion, each matching paragraph counted as one match; DOCUMENT-012 (ADR-025) later counts each highlighted non-overlapping occurrence while keeping the same matching predicate. Document metadata, title, section titles, and empty paragraphs are not searched. No editing, replace, regex, fuzzy matching, diacritic normalization, or cross-document search is added.
- On query change, the first match becomes current and is scrolled into view; at DOCUMENT-010 completion previous/next moved by one paragraph and wrapped around, and DOCUMENT-012 (ADR-025) later moves by each highlighted occurrence instead. Per-paragraph `GlobalKey`s are created on successful load, cleared/replaced on reload or controller/document-ID changes, and used after a frame with `Scrollable.ensureVisible` (`NexorMotion.fast`, `NexorMotion.standard`, top alignment); missing/unmounted keys are ignored.
- Clearing the query keeps the panel open, scroll position unchanged, and disables navigation. Search is presentation-only over the already-loaded document and makes no repository writes; loading/error/Retry, empty content, read-only rendering, rename, deletion, and titled-section contents behavior are preserved.
- Non-goals for DOCUMENT-010 (match highlighting was later added by DOCUMENT-011; ADR-024; occurrence-level counts/navigation by DOCUMENT-012; ADR-025): editing/replace, regex/fuzzy/diacritic search, metadata/section-title search, cross-document search, AI, cloud sync, import/export/share, router/deep links, new dependencies, or platform/Kotlin changes.

### In-document search match highlighting (DOCUMENT-011; ADR-024)

- DOCUMENT-011 added presentation-only matched-text highlighting over the DOCUMENT-010 paragraph-level search model. `_ParagraphView` renders a matching paragraph as `Text.rich` while preserving original text and casing; every non-overlapping literal occurrence gets a themed highlight span. Non-matching paragraphs and inactive, no-match, cleared, or closed queries render plain `Text` with the existing `bodyLarge`/1.5 style and no rich spans.
- Highlight ranges are found with a lowercase lookup plus an index map back to original text offsets. Search remains limited to visible non-empty paragraph text; metadata, document title, section headings, and empty paragraphs are unsearched.
- At DOCUMENT-011 completion, only the current matching paragraph used `primaryContainer`/`onPrimaryContainer` with `FontWeight.w600`, other matching paragraphs used `secondaryContainer`/`onSecondaryContainer` with regular weight, and previous/next moved emphasis by paragraph. DOCUMENT-012 (ADR-025) later changed counts/navigation to each highlighted occurrence and applied primary/bold emphasis only to the current occurrence; clear, close, whitespace/no-match, loading, retry, and controller/document replacement still remove highlighting.
- Search remains presentation-only with no repository writes; loading/error/Retry, empty-content guidance, read-only behavior, rename, deletion, titled-section contents, and pending-mutation visibility behavior are preserved.
- Non-goals for DOCUMENT-011 (occurrence-level counts/navigation were later added by DOCUMENT-012; ADR-025): scrolling to individual occurrences within a paragraph, editing/replace, regex/fuzzy/diacritic search, metadata/title/section-title/cross-document search, annotations, share/import/export, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

### In-document search occurrence counting and navigation (DOCUMENT-012; ADR-025)

- `DocumentViewerPage` keeps the DOCUMENT-010 matching predicate and DOCUMENT-011 highlight spans, but stores an ordered `_SearchOccurrence` list (`paragraphId`, `rangeIndex`) with one entry per highlighted occurrence across visible paragraphs. The status row reports the current occurrence over total occurrences (e.g. `"2 of 4 matches"`), and the search panel's `hasMatches` flag and previous/next enabled state follow this occurrence list.
- On query change, the first occurrence becomes current and its paragraph is scrolled into view; previous/next move by one occurrence with wrap-around at both ends, reusing the existing paragraph `GlobalKey` anchors and `Scrollable.ensureVisible` (`NexorMotion.fast`/`standard`, top alignment). Moving between occurrences in the same paragraph may keep the scroll position unchanged.
- `_currentSearchOccurrence` is passed through `_ViewerContent` and `_SectionView` to `_ParagraphView` as the current range index for that paragraph. Only that span uses `primaryContainer`/`onPrimaryContainer` with `FontWeight.w600`; every other occurrence, including others in the same paragraph, uses `secondaryContainer`/`onSecondaryContainer` with regular weight. Original casing and full text are preserved.
- Clearing, closing, whitespace/no-match queries, loading, retry, and controller/document replacement clear occurrences, current index, and highlighting. Search remains read-only, ephemeral, and presentation-only with no repository writes; empty/no-match states, read-only viewer behavior, contents, rename, delete, loading/error/Retry, stale-library availability, and pending-mutation visibility behavior are preserved.
- Non-goals: scrolling to the exact position of an individual occurrence within a paragraph, editing/replace, regex/fuzzy/diacritic search, metadata/title/section-title/cross-document search, annotations, share/import/export, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

### Current-section indication in the contents sheet (DOCUMENT-013; ADR-026)

- `DocumentViewerPage` owns one `ScrollController` for the existing `SingleChildScrollView`, attaches a scroll listener in `initState`, and removes/disposes both with the viewer. The scroll view keeps `contentKey` and the existing section `GlobalKey` anchors and `Scrollable.ensureVisible` jumps.
- `_computeCurrentSectionId` considers only titled visible sections in the same document order as the contents list. For each section with a mounted, attached, laid-out `RenderBox`, it computes the section's top offset relative to the reading viewport via `RenderAbstractViewport.getOffsetToReveal(renderObject, 0.0).offset - scrollController.position.pixels` and selects the smallest absolute distance, preferring the later section on ties and falling back to the first titled section if no render box can be measured. It returns `null` when the viewer is not ready, has no scroll clients, or has no titled visible sections.
- The current-section ID refreshes on scroll-controller changes (user scrolling and contents/search scroll animations), post-frame after a successful document load, after a contents selection scroll finishes, and post-frame after opening or closing the search panel. Reload, Retry, and controller/document-ID replacement clear the ID. Metadata-only title rename keeps it because section IDs/titles are unchanged.
- `_openContents` passes the computed current-section ID into `_SectionContentsSheet`; the matching `ListTile` sets `selected: true` with `selectedTileColor: colorScheme.secondaryContainer` and `selectedColor: colorScheme.onSecondaryContainer`, retaining `ListTile`'s built-in selected/button semantics. Non-current rows keep the same colors as constructor parameters so only `selected` controls styling. The modal barrier prevents reading scroll while the sheet is open, so the selection is computed on open and reflected on the next open after a jump.
- Titles-only listing, jump alignment/motion, search counts/navigation/highlighting, rename, delete, loading/error/Retry, empty-content, stale-library availability, read-only behavior, and pending-mutation action visibility are preserved. No controller APIs, persistence, network, logging, new dependencies, or platform/Kotlin changes are introduced.
- Non-goals: untitled-section entries, in-sheet search/filter or previews, live-updating an open sheet, auto-scroll on open, page navigation, zoom/layout controls, annotations, editing/replace, import/export/share, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

### Current-section app-bar reading indicator (DOCUMENT-014; ADR-027)

- `DocumentViewerPage` reuses the DOCUMENT-013 current-section state (`_currentSectionId` and its scroll/viewport refresh behavior) for the app-bar title. A getter returns the matching titled visible section title when the viewer is `ready`, or the first titled visible section as the pre-measurement fallback, or `null` when loading/error or when no titled visible sections exist.
- `AppBar.title` renders `currentSectionTitle ?? 'Document'` as a single-line `Text` keyed by `DocumentViewerPage.currentSectionTitleKey` with `maxLines: 1` and `TextOverflow.ellipsis`. When a section title is shown, the text gets `semanticsLabel: 'Current section: <title>'`; the "Document" fallback keeps default semantics. The title updates through the existing current-section `setState` on scrolling, contents jumps, search-driven scrolling, load completion, and search-panel layout changes.
- All existing app-bar actions and behavior remain unchanged: contents, search, rename, delete, loading/error/Retry, pending-mutation progress/hiding, stale-library availability, empty-content rendering, and the body document title. No new controller APIs, persistence, network, logging, dependencies, or platform/Kotlin changes are introduced.
- Non-goals: reading progress bars or percentages, section position counters, animated title transitions, tapping the title to open contents, auto-scroll, untitled-section entries, in-sheet search/filter, page navigation, zoom/layout controls, annotations, editing/replace, import/export/share, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

## Engine boundaries

Define interfaces for import adapters, renderers, extraction engines, OCR engines, editor commands, export adapters, TTS engines, AI providers, and background task execution. Avoid tying domain entities to a specific third-party package.

## Local-first persistence

Use local database and app-managed files initially. Define interfaces so a future remote implementation could be added, but do not add cloud SDKs or sync now. Secure API credentials using platform-backed secure storage; never store secrets in ordinary app tables or logs.

### Storage contract baseline (STORAGE-001)

- `lib/core/storage/key_value_store.dart`: asynchronous string key/value contract for settings and small metadata (JSON/typed encoding is the caller's responsibility). Secrets are explicitly out of scope for this store.
- `lib/core/storage/file_store.dart`: app-managed binary storage with chunked `Stream<List<int>>` reads/writes, existence checks, deletion, immediate-child listing, and `readBytes`/`writeBytes` convenience extensions. Implementations create missing parents, replace existing files, and preserve previous content when a write stream fails.
- `lib/core/storage/storage_path.dart`: validated relative forward-slash `StoragePath` value object rejecting absolute paths, traversal, backslashes, and empty/NUL segments.
- `lib/core/errors/storage_exceptions.dart`: typed `StorageException` hierarchy (`InvalidStoragePathException`, `StorageNotFoundException`, and `StorageIoException` for underlying adapter I/O failures added by STORAGE-003).
- `lib/core/storage/testing/`: `InMemoryFileStore` and `InMemoryKeyValueStore` test doubles. `shared_preferences` is admitted for the preferences-backed `KeyValueStore` adapter (ADR-011) and `path_provider` for the app-private `FileStore` adapter (ADR-013); no database, SAF, or user-facing file-access package has been adopted yet.

### Persistent key/value adapter (STORAGE-002)

- `lib/platform/storage/shared_preferences_key_value_store.dart`: `SharedPreferencesKeyValueStore implements KeyValueStore` over `SharedPreferencesAsync` from `shared_preferences ^2.5.6` (Flutter Authors, BSD-3-Clause). On Android, `shared_preferences_android 2.5.5` uses an AndroidX DataStore preferences namespace.
- `read`/`write`/`delete`/`keys` map to `getString`/`setString`/`remove`/`getKeys`; `clear` removes only the keys reported by `getKeys` via an explicit allow-list, following the plugin's recommendation to avoid wiping unrelated preferences.
- Values are local, app-private, and not encrypted; secrets remain out of scope. The adapter is plain Dart over the plugin and uses no custom Kotlin code. Tests use `InMemorySharedPreferencesAsync` from the declared dev dependency `shared_preferences_platform_interface ^2.4.2`.

### App-private file-system adapter (STORAGE-003)

- `lib/platform/storage/file_system_file_store.dart`: `FileSystemFileStore implements FileStore` over `dart:io`, rooted at `getApplicationSupportDirectory()` from `path_provider ^2.1.6` (ADR-013; on Android this is `Context.getFilesDir()`, app-private and non-user-visible). The root is resolved lazily, cached only after success, and injectable via `RootDirectoryResolver` for tests.
- `StoragePath` segments are joined under the root using `Platform.pathSeparator`. Type checks and listings use `followLinks: false` and only regular files are treated as stored entries.
- Writes create missing parents, stream chunks into a unique temporary file under `<root>/.nexor-tmp/`, flush/close, then rename over the target. On an input-stream or filesystem failure the temporary file is removed and the previous target file remains intact. `.nexor-tmp` is an internal staging directory and must not hold user data; crash leftovers stay outside user directories.
- `read`/`delete` throw `StorageNotFoundException` for missing or non-file paths. `list` returns sorted immediate regular-file names only and returns an empty list for missing or non-directory paths. Underlying `FileSystemException`s and root-resolution failures are wrapped in `StorageIoException`; input-stream errors are rethrown unchanged after cleanup.
- The adapter is app-private but unencrypted (secrets out of scope). It is wired into `NexorApp`/`main.dart` through `FileStoreDocumentRepository` and the document library (DOCUMENT-004); `FileStoreDocumentRepository` (DOCUMENT-002) is its first data-layer consumer and integration-test user. Android Storage Access Framework import/export remains unimplemented.

### Settings persistence baseline (SETTINGS-001)

- `lib/features/settings/domain/app_settings.dart`: pure-Dart immutable `AppSettings` value object with `AppThemeMode` (`system`, `light`, `dark`), defaults (`themeMode: system`, `dynamicColorEnabled: false`, `hapticsEnabled: true`, `animationsEnabled: true`), `copyWith`, and value equality.
- `lib/features/settings/domain/settings_repository.dart`: `SettingsRepository` contract (`load`, `save`). Typed failures live in `domain/settings_exceptions.dart` (`InvalidSettingsException`, `UnsupportedSettingsSchemaException`, and `SettingsOperationException` for unexpected load/save failures wrapped by the controller).
- `lib/features/settings/data/key_value_settings_repository.dart`: stores one schema-versioned JSON object (current version `1`) under key `app.settings` in a `KeyValueStore`. Missing key returns defaults; missing fields in a supported schema fall back to defaults; malformed JSON, wrong field types, or unsupported schema versions throw typed errors instead of being silently overwritten. Secrets remain out of scope for this store. `SharedPreferencesKeyValueStore` (STORAGE-002) provides the persistent `KeyValueStore` adapter; `lib/main.dart` composes it into this repository for `NexorApp`.

### Settings application and UI (SETTINGS-002)

- `lib/features/settings/application/settings_controller.dart`: pure-Dart `SettingsController` with `SettingsStatus` (`loading`, `ready`, `error`), listener add/remove, typed `loadError`/`saveError`, and an `isSaving` guard. `load` maps repository failures into error state; update methods save optimistically and revert on failure; `resetToDefaults()` explicitly saves defaults to recover from a load error. Unexpected failures become `SettingsOperationException`.
- `lib/features/settings/presentation/settings_page.dart`: Material 3 Settings screen rendered in the shell's Settings destination. Shows a loading state, an explicit load-error card with Retry and Reset to defaults (Reset replaces newer/corrupt data after the user invokes it), and otherwise the Appearance section (theme-mode `SegmentedButton` for System/Light/Dark, plus a disabled, value-false Dynamic color placeholder marked not yet available) and Feedback & motion switches for Haptic feedback and Animations. Save failures show an inline error banner and revert the last change; failure while resetting is shown on the error card.
- `NexorApp` applies the persisted theme mode to `MaterialApp` and owns the controller lifetime. Haptic feedback and animation toggles are persisted preferences; they are not yet enforced globally by platform/navigation behavior. Dynamic color remains disabled until platform wallpaper-color support is implemented.

## Background execution

Persist task ID, type, input references, status, progress, checkpoint, retry metadata, and timestamps. Use bounded concurrency, chunking, cancellation, and memory-aware scheduling. UI must remain responsive. Recovery must reconcile persisted task state with Android's actual execution state.
