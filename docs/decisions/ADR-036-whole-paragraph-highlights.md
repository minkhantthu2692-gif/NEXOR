# ADR-036: Whole-paragraph highlights in the viewer

- Status: Accepted
- Date: 2026-12-26
- Related task: DOCUMENT-022

## Context

DOCUMENT-019 through DOCUMENT-021 added reader notes stored apart from the canonical document JSON. DOCUMENT-021 deferred text-range highlights. Readers also want a lighter marker: highlight a whole paragraph to find important passages again. Selecting arbitrary text ranges would need selection UI, offset handling, and decisions about overlapping ranges. A whole-paragraph mark gives a useful highlight feature without changing the document model or its JSON.

The viewer already marks paragraphs with `GlobalKey` anchors and renders per-paragraph actions (notes). Search highlights use `primaryContainer`/`secondaryContainer` text spans inside paragraphs, so paragraph marks must stay visually distinct from search matches.

## Decision

- Store highlights apart from the canonical document JSON in a separate local store, mirroring notes (ADR-033, ADR-035). `DocumentHighlight` (`lib/features/documents/domain/document_highlight.dart`) is a value object with a non-blank `paragraphId`; a paragraph is either highlighted once or not highlighted. No text offsets, colors, or timestamps are stored.
- `DocumentHighlightRepository` (`read`, `write`, `delete`) stores highlights per document. `FileStoreDocumentHighlightRepository` writes one JSON file per document at `document_highlights/highlights-<hex UTF-8 document id>.json` using the same hex file-name scheme and 120-byte ID limit as the document and notes repositories. A missing file means "no highlights"; `delete` is idempotent.
- `DocumentHighlightJsonCodec` defines its own `schemaVersion: 1` payload `{"schemaVersion":1,"documentId":"...","highlights":[{"paragraphId":"..."}]}` with strict field checking, a matching `documentId`, no duplicate paragraphs, and non-blank paragraph IDs. Unsupported versions throw `UnsupportedDocumentSchemaException` with `supportedVersion: 1`.
- `DocumentHighlightEditor` (pure Dart) exposes `toggle(highlights, {paragraphId})`, which adds a missing highlight at the end or removes an existing one while keeping the order of the others, and `contains(highlights, paragraphId)`. Blank paragraph IDs throw `InvalidDocumentException`. Results are unmodifiable.
- `DocumentViewerPage` accepts an optional `documentHighlightRepository`. After a document loads ready, saved highlights are read (a read failure shows a SnackBar and leaves the viewer readable without highlights). When the repository is configured, each visible paragraph gets a compact trailing Material 3 `IconButton` in a shared action row with the paragraph's `Add note` button: key `DocumentViewerPage.highlightButtonKey(paragraphId)` (`document-viewer-highlight-button-<paragraphId>`), `Icons.highlight_outlined` / selected `Icons.highlight`, tooltip `Highlight paragraph` / `Remove highlight`, and `isSelected` semantics. A highlighted paragraph body is wrapped in a padded `tertiaryContainer` rounded `Container` keyed `DocumentViewerPage.highlightContainerKey(paragraphId)` (`document-viewer-highlight-<paragraphId>`) and uses `onTertiaryContainer` text; notes remain separate cards below. Highlighting does not touch paragraph text, the canonical document, or search match spans (which use `primaryContainer`/`secondaryContainer`).
- Tapping the highlight button calls `DocumentHighlightEditor.toggle` and writes the full updated list through `DocumentHighlightRepository.write`. While writing, highlight buttons are disabled and a token discards stale completions. Success shows `Paragraph highlighted` or `Highlight removed`; storage failures show typed, non-secret SnackBar guidance and keep the previous highlights. Highlights stay available in stale-library states because they do not use `DocumentLibraryController.save`.
- After a confirmed document deletion succeeds and the viewer pops, the viewer removes that document's highlight file next to the existing notes cleanup; a cleanup failure shows a separate non-secret SnackBar.
- `NexorApp`, `createNexorRouter`, and `main.dart` now require/pass a `DocumentHighlightRepository` (`FileStoreDocumentHighlightRepository(FileSystemFileStore())` in production). `DocumentLibraryPage` and `DocumentViewerPage` accept it as optional and forward it to the viewer; without it highlight buttons and highlight styling are hidden.
- Non-goals: text-range selection/highlights, highlight colors or styles, notes or overview changes, text editing, search changes, canonical document model/JSON schema changes, migrations, new dependencies, logging, network access, or platform/Kotlin changes.

## Rationale

A separate, versioned per-document file keeps highlights independent from both the imported document JSON and the notes file, matching the established notes pattern without a migration. Keying highlights by paragraph ID keeps persistence and rendering deterministic, makes toggle semantics simple, and lets search match colors stay distinct. Reusing the per-paragraph action row and Material 3 color roles keeps the UI consistent and accessible.

## Consequences

- Highlighting and unhighlighting a paragraph never changes the canonical document files or notes files.
- Highlights for paragraphs that no longer exist in the document stay in the highlight file but are not shown.
- Deleting a document removes its highlights only after the document delete succeeds; a cleanup failure leaves orphaned highlight files under `document_highlights/` that are not shown anywhere.
- New local files under `document_highlights/` are added, but no new dependencies, network access, permissions, logging, or Kotlin/platform code are added.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed (91 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test -r compact`: passed (338 tests: 309 prior + 29 new tests: 23 unit and 6 page widget tests).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed (62 tests).
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 16.4s, total 20.6s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,730,897 bytes).
- No Android device/emulator was attached, so on-device rendering and touch behavior of the highlight controls were not executed.
