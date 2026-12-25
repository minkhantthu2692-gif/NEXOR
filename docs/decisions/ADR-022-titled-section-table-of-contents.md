# ADR-022: Titled-section table of contents in the paragraph viewer

- Status: Accepted (extended by ADR-026 for DOCUMENT-013 current-section indication, by ADR-029 for DOCUMENT-016 untitled-section contents entries, and by ADR-030 for DOCUMENT-017 bottom page navigation)
- Date: 2026-12-25
- Related task: DOCUMENT-009

## Context

DOCUMENT-006 delivered a read-only paragraph viewer that renders all visible sections in one scrolling column. Documents can contain multiple titled sections, but the viewer offered no way to move directly to one. A minimal in-document table of contents was needed without adding search, page navigation, content editing, zoom/layout controls, annotations, or new dependencies.

## Decision

- Derive the table of contents from the viewer's existing `_visibleSections` result:
  - include only visible sections whose `title` is non-null, in document order;
  - if there are no titled visible sections, show no contents action and keep current viewer behavior unchanged.
- Add a Material 3 app-bar action on `DocumentViewerPage`:
  - icon `Icons.toc`, tooltip "Table of contents", key `contentsButtonKey`;
  - shown whenever the viewer is `ready` and titled visible sections exist, including retained-card viewing while the library is in a stale-refresh error state because navigation is read-only;
  - hidden during viewer loading/error and while a rename or delete mutation is pending, preserving the existing single progress-indicator busy state;
  - rename and delete availability remain unchanged (both still require a ready library and no pending mutation).
- Show a Material 3 modal bottom sheet (`showModalBottomSheet<String>`, `showDragHandle: true`):
  - a "Contents" header and a `ListView` of `ListTile`s for titled visible sections in document order, using `Icons.notes_outlined` and a keyed row per section;
  - tapping a row returns the section ID; barrier/back/drag dismissal returns `null` and performs no movement.
- Maintain one `GlobalKey` per titled visible section when a document loads successfully; clear keys on reload and controller/document-ID replacement.
  - After the sheet closes with a section ID, resolve its key and call `Scrollable.ensureVisible` on the section context with `NexorMotion.medium` duration, `NexorMotion.standard` curve, and `alignment: 0`.
  - Ignore a missing/unmounted key or dismissed sheet.
- Keep loading, error/Retry, empty-content, read-only content, rename, and delete behavior unchanged. No domain, codec, repository, controller, platform, or dependency changes.
- Non-goals: untitled-section entries (later added by DOCUMENT-016; ADR-029), search, page navigation (later added as bottom page navigation by DOCUMENT-017; ADR-030), zoom/layout controls, annotations, content editing, import/export, AI, cloud sync, router/deep links, new dependencies, or platform/Kotlin changes.

## Rationale

A titled-section contents sheet is a small, familiar Material 3 navigation aid that works entirely with the document already loaded by `DocumentViewerPage`. Using existing section titles and the current `SingleChildScrollView` avoids expanding the domain/controller APIs or introducing a new routing/state system. Keeping the action available in the stale-library state is honest because jumping within loaded content needs no repository access, while rename/delete remain gated by the controller's ready-library requirement. Keying section widgets and delegating to `Scrollable.ensureVisible` reuses Flutter's scrolling physics and motion tokens rather than building a second navigation model.

## Consequences

- At DOCUMENT-009 completion, documents without titled sections hid the contents action; untitled sections still rendered but were not listed. DOCUMENT-016 (ADR-029) later extended the contents sheet to all visible sections, creating anchors for untitled rows and using presentation-only `Untitled section N` labels.
- The contents menu lists section titles (or generated untitled fallback labels), not paragraph previews. Current-section indication was later added by DOCUMENT-013 (ADR-026) without adding previews; DOCUMENT-016 (ADR-029) later added untitled-section entries while keeping current-section indication limited to titled sections.
- Section anchors are backed by `GlobalKey`s in the existing non-virtualized `SingleChildScrollView`. All visible sections remain built; a future virtualized reader would need controller-based anchors instead.
- Renaming a document changes only document metadata, not section titles/IDs, so section keys remain stable for the viewer's lifetime. Reload or controller/document-ID changes reset keys.
- The action opens a modal bottom-sheet route but adds no router, deep link, or navigation-stack integration. No new dependencies or platform code were added.

## Validation notes

- `dart format lib test`: passed, 69 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r compact`: passed, 237 tests (234 prior + 3 table-of-contents page widget tests: titled-section jump and filtered list, documents without titled sections, and stale-library availability).
- `flutter build apk --debug --target-platform android-arm64`: passed in 21.9s, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,449,562 bytes).
- No Android device/emulator was attached, so installation and on-device runtime behavior were not validated; remote CI was not verified from this environment.
- Before this task began, the user authorized continuing and committing/pushing `DOCUMENT-008`; `DOCUMENT-008` was committed as `e52a4ee` and pushed to `origin/main` (`5ada3ed..e52a4ee`). `DOCUMENT-009` was later committed as `9bb7a6e` and pushed to `origin/main` (`e52a4ee..9bb7a6e`) with explicit user authorization.
