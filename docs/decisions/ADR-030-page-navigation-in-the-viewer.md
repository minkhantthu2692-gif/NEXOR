# ADR-030: Page navigation in the viewer

- Status: Accepted
- Date: 2026-12-25
- Related task: DOCUMENT-017

## Context

DOCUMENT-006 (ADR-019) renders a loaded document as one continuous scrollable column of visible sections and paragraphs. The canonical model already carries declared pages (`Document.pages`) and paragraph page references (`ParagraphBlock.pageId`), but the viewer has no way to move between pages or see which page is being read. DOCUMENT-009 through DOCUMENT-016 added contents, search, current-section indication, reading progress, and untitled-section entries without using page references.

The viewer already owns one non-virtualized `SingleChildScrollView`, a `ScrollController`, and per-paragraph `GlobalKey` anchors. Page navigation can therefore reuse existing render geometry and scrolling without changing the domain model, persistence, or document loading.

## Decision

- Derive navigable page targets from the viewer's existing visible-content filtering:
  - consider `Document.pages` in document order;
  - map each page ID to the first paragraph in document order returned by `_visibleParagraphs(document.sections)` whose `pageId` matches;
  - include only declared pages that have such a paragraph, with no invented targets for pages lacking visible linked content;
  - number included targets consecutively (`1..N`) for display, ignoring gaps caused by skipped pages.
- Show a fixed bottom page-navigation bar only when the ready viewer has more than one navigable target. Hide it in loading/error states and whenever pages are absent, unlinked, or fewer than two navigable pages exist.
- Add presentation-only Material 3 navigation controls:
  - `pageNavigationBarKey = Key('document-viewer-page-navigation')`, `pageIndicatorKey = Key('document-viewer-page-indicator')`, `previousPageButtonKey = Key('document-viewer-page-previous')`, and `nextPageButtonKey = Key('document-viewer-page-next')`;
  - a `surfaceContainer` bar with a top `outlineVariant` border, previous/next chevron `IconButton`s with tooltips `Previous page` and `Next page`, disabled at the boundaries;
  - a centered single-line indicator with `titleSmall` styling: use the page label when present, otherwise generate `Page <position> of <total>`; when a page label exists, show `Page <position> of <total>` as a secondary `bodySmall` line in `onSurfaceVariant`;
  - merge the two indicator text lines with `MergeSemantics` and ellipsize long labels.
- Track the current page in viewer state:
  - when a target is selected, set a pending page ID and the current page ID, then scroll the target's first-paragraph anchor into view with `Scrollable.ensureVisible`, `NexorMotion.medium`, `NexorMotion.standard`, `alignment: 0`, and clear the pending ID in `finally`;
  - preserve the pending target during the scroll animation instead of letting intermediate scroll notifications replace it;
  - otherwise compute the current page as the navigable target anchor nearest the top of the reading viewport, with ties preferring the later page and a fallback to the first navigable page;
  - extract the shared nearest-anchor measurement used by current sections and current pages, keeping the existing section semantics unchanged;
  - reset current/pending page state on reload, Retry, and controller/document-ID replacement, and refresh page state together with current section and reading progress on the existing scroll/layout refresh triggers.
- Preserve existing read-only viewer behavior:
  - contents navigation (including untitled-section entries), current-section indication/app-bar titles, reading-progress bar, paragraph search with occurrence navigation/highlighting, title rename, confirmed deletion, loading/error/Retry, empty-content guidance, stale-library availability, pending-mutation behavior, and back navigation remain unchanged;
  - the page bar remains available during retained-card stale-library states because it only scrolls already-loaded content; it is hidden during loading/error and does not depend on rename/delete availability;
  - page navigation makes no repository writes and adds no persistence, logging, network access, new dependencies, or platform/Kotlin changes.
- Non-goals: pixel-accurate PDF pagination, page thumbnails, page-jump dialogs/inputs, page filtering or separate page screens, page numbers from source files, bookmarks, zoom/layout controls, in-sheet search/filter, content editing/replace, annotations, import/export/share, AI, cloud sync, router/deep links, or domain/model/codec/repository/controller changes.

## Rationale

Continuous scrolling is existing, accessible viewer behavior, so page navigation is safer and simpler as a scroll-to-anchor control than as a new paging layout. The model already links paragraphs to declared pages, and the viewer already keys every visible paragraph, making the first visible paragraph of a page a natural anchor. Limiting navigation to pages with visible linked content avoids dead targets, while consecutive display positions keep `Page X of N` meaningful for the pages that can actually be reached. A persistent Material 3 bottom bar makes previous/next navigation and the current page visible without competing with the app bar, section title, progress indicator, and search controls.

## Consequences

- Documents with at least two navigable pages show previous/next controls and a current-page indicator while reading; documents without page references or with fewer than two navigable pages remain unchanged.
- The page indicator reflects the nearest navigable page anchor while scrolling, jumps, contents navigation, and search-driven scrolling; tapping next/previous animates to the first paragraph anchor of the adjacent navigable page.
- A page can appear in `Document.pages` but be omitted from navigation when it has no visible paragraph with that page ID (for example an empty page, a page whose paragraphs are outside the visible filtering, or a dangling reference). Empty documents continue to show empty-content guidance with no page bar.
- Page labels are presentation-only: absent labels fall back to `Page X of N`, labels are not persisted or made unique, and position counts only the navigable targets rather than declared page indices.
- Current-page tracking shares the existing nearest-anchor geometry and non-virtualized scroll view, so each refresh iterates navigable pages and depends on paragraph render objects remaining built. A future virtualized reader would need a different anchor strategy.
- Page anchors are paragraph keys, so metadata-only title rename does not disturb them; reload, Retry, and controller/document-ID replacement rebuild the keys and reset the tracked page. No new dependencies or platform code were added.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed, 69 files, 0 changed.
- `flutter analyze`: passed, `No issues found!`.
- `flutter test -r compact`: passed, 251 tests (248 prior + 3 new page widget tests).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 41 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 15.3s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,477,763 bytes, timestamp 12/25/2026 8:49:54 PM).
- No Android device/emulator was attached (`adb devices -l` was empty), so installation and on-device runtime behavior were not validated.
- `DOCUMENT-017` was committed as `af3d0e3` and pushed to `origin/main` with explicit user authorization (`2e62f0a..af3d0e3`); remote CI through `af3d0e3` was not verified.
