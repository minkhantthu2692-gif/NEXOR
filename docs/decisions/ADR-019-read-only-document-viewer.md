# ADR-019: Read-only document viewer from the Home library

- Status: Accepted (section/page navigation later added by ADR-022/ADR-029 and ADR-030; APP-003/ADR-031 later routes the viewer at `/home/documents/:documentId` via `go_router` while keeping the standalone `MaterialPageRoute` fallback in `DocumentLibraryPage`)
- Date: 2026-12-25
- Related task: DOCUMENT-006

## Context

After DOCUMENT-005, users could create and list local documents on Home, but document cards were not interactive. `DocumentLibraryController.loadDocument` existed and had unit tests, yet no UI exercised a fresh single-document read. A minimal viewer was needed to inspect stored metadata and paragraph text without introducing editing, deletion, import/export, or a routing framework.

## Decision

- Add `DocumentViewerPage(controller, documentId)` in `lib/features/documents/presentation/document_viewer_page.dart`.
- Open it from a document card using `Navigator.of(context).push(MaterialPageRoute<void>(...))`:
  - the card's `ListTile.onTap` opens the viewer and a trailing chevron signals the interaction;
  - the viewer is a full-screen route with its own Material 3 `Scaffold`/`AppBar` titled "Document" and standard back navigation;
  - no router package, named routes, deep links, or shell destination state is added.
- Load document data through `DocumentLibraryController.loadDocument(documentId)` in `initState` and on Retry:
  - the page keeps local loading/ready/error state and uses a load token to discard stale completions and stop after dispose;
  - it does not subscribe to controller changes, mutate the library list, or call the repository directly;
  - typed failures come from `controller.operationError`; unexpected/missing state falls back to generic guidance;
  - `didUpdateWidget` reloads if the injected controller or document ID changes.
- Render ready content in a centered Material 3 `SingleChildScrollView` constrained to 760px:
  - title (`headlineSmall`, header semantics), provenance icon/label, localized updated date, and authors when present;
  - sections that contain a title or paragraphs with non-empty runs, with section titles (`titleMedium`) and paragraph text formed by joining `TextRun.text` in order (`bodyLarge`, height 1.5);
  - a "No content yet" card with "This document has no text content yet." when no visible sections exist (for example, a newly created document);
  - read-only UI only: no text fields, edit/rename/delete/share/import controls.
- Viewer error states are non-destructive with a Retry button and typed, non-secret guidance for missing documents, newer-schema documents, storage read failures, operation failures, and fallback errors. Retry re-invokes `loadDocument`.
- Extract the shared provenance label/icon mapping used by the library card and viewer into `lib/features/documents/presentation/document_source_display.dart`.
- Cards remain openable when the library is in the stale-refresh error state with retained documents because `loadDocument` does not require a ready library.
- Non-goals: inline editing, rename/delete, share/export/import, section/page navigation (later added by DOCUMENT-009/DOCUMENT-016 and DOCUMENT-017; ADR-022/ADR-029/ADR-030), table of contents, search, annotations, zoom/layout controls, AI, cloud sync, router/deep links, schema/codec/repository/controller changes, new dependencies, or platform/Kotlin changes.

## Rationale

Using the existing controller's fresh-read API keeps the viewer aligned with the application boundary and exercises `loadDocument` without introducing persistence or state-management concepts. A plain `MaterialPageRoute` gives standard Android back behavior and keeps the reader independent of the surrounding destination shell while remaining within Flutter's built-in navigation. Local page state is sufficient because the viewer reads once and offers explicit Retry; it does not need to react to unrelated library refreshes. Restricting content to metadata and paragraph runs honestly reflects the current v1 model instead of implying editor or rich-reader support.

## Consequences

- Tapping a library card opens a full-screen read-only viewer; back returns to Home with the same library state underneath. The bottom navigation bar/rail is hidden while the viewer is open, and there is no deep link into the viewer.
- `DocumentLibraryController.loadDocument` is now exercised by the UI; `save` and `delete` remain unexercised. Calling `loadDocument` still clears/sets `operationError` and notifies controller listeners as defined by ADR-016.
- The viewer reads the selected document once when opened and on Retry. It does not auto-update if the underlying file changes while open and does not block concurrent library refreshes.
- Paragraphs with empty run lists are skipped; a document with no section titles and no paragraphs with runs shows empty-content guidance. Only paragraph blocks exist in v1, so tables, images, styles, and page layout are not rendered.
- Viewer failures leave stored files untouched and offer only Retry. Error text does not expose file paths, IDs, or document content.
- No new dependency, route configuration, or platform code is introduced.

## Validation notes

- `dart format lib test` / `dart format --output=none --set-exit-if-changed .`: passed, 65 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r expanded`: passed, 220 tests (215 prior + 4 page viewer widget tests + 1 app integration test).
- `flutter build apk --debug --target-platform android-arm64`: passed in 15.1s, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,435,895 bytes).
- No Android device/emulator was attached, so installation and on-device runtime behavior were not validated; remote CI was not verified from this environment.
- DOCUMENT-005 was committed and pushed as `4cb9f94` with separate user authorization before this task began.
