# ADR-028: Viewer reading-progress indicator

- Status: Accepted (extended by ADR-030 for DOCUMENT-017 bottom page navigation, which shares the viewer's scroll/layout refresh without changing reading progress)
- Date: 2026-12-25
- Related task: DOCUMENT-015

## Context

DOCUMENT-013 (ADR-026) added current-section tracking and contents highlighting, and DOCUMENT-014 (ADR-027) surfaced the current section title in the viewer app bar. Readers can see which titled section is nearest the viewport top, but the viewer still has no coarse indication of how far through the document they have scrolled.

`DocumentViewerPage` already owns the `ScrollController` attached to the non-virtualized `SingleChildScrollView`, and already listens for scroll and layout changes to refresh the current-section state. Reading progress can therefore be derived from the existing scroll position without new controller APIs, persistence, routing, or dependencies.

## Decision

- Track a determinate `_readingProgress` value in `DocumentViewerPage`, computed from the existing `ScrollController`:
  - return `0` when the viewer is not `ready`, has no loaded document or scroll clients, or lacks content/viewport dimensions;
  - return `1` when `maxScrollExtent <= 0`, treating any non-scrollable document as fully visible/complete;
  - otherwise return `(position.pixels / position.maxScrollExtent).clamp(0.0, 1.0)`.
- Recompute progress alongside the DOCUMENT-013 current-section state on the same scroll-controller notifications, post-frame after a successful document load, after contents jumps, and post-frame after opening/closing the search panel and search-driven scrolling. Reset progress to `0` on load/Retry and controller/document-ID replacement. Call `setState` when either the current-section ID or reading progress changes.
- Add `DocumentViewerPage.readingProgressKey = Key('document-viewer-reading-progress')`.
- Render a dedicated `_ViewerReadingProgress` `PreferredSizeWidget` through `AppBar.bottom` only while the viewer is `ready`:
  - height `NexorSpacing.xs` (4 logical pixels) for a slim indicator directly under the app bar;
  - a determinate Material 3 `LinearProgressIndicator` keyed by `readingProgressKey`, `value: _readingProgress`, and `minHeight: NexorSpacing.xs`;
  - screen-reader semantics from the indicator's built-in progress-bar wrapper: label `Reading progress`, value `NN%` (whole-percent rounded), minimum `0`, maximum `100`, and progress-bar role;
  - use the existing `NexorTheme` progress-indicator styling and primary/track color roles; do not add a percentage label, custom painter, animation, or app-bar action.
- Keep loading/error states without an `AppBar.bottom` indicator. Preserve the DOCUMENT-014 current-section app-bar title, all existing app-bar actions, and all existing behavior:
  - contents listing (later extended to untitled visible sections by DOCUMENT-016; ADR-029), selected-row styling/semantics, and `Scrollable.ensureVisible` jumps/motion;
  - in-document search matching, occurrence counts/navigation/wrapping, highlighting, clear/close states, and search-panel layout;
  - title rename, confirmed deletion, loading/error/Retry, empty-content guidance, read-only rendering, stale-library availability, pending-mutation action visibility/progress, back navigation, and the reading-content document title.
- Keep the change presentation-only: no repository writes, persistence, logging, network access, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.
- Non-goals: page navigation or page numbers (later added as bottom page navigation by DOCUMENT-017; ADR-030), section position counters, precise percentage labels on screen, time-remaining estimates, jump-to-percentage, bookmarking, in-sheet search/filter, editor/replace, annotations, import/export/share, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

## Rationale

The existing scroll position is the simplest stable source for coarse reading progress: it requires no document-length calculation beyond Flutter's own `maxScrollExtent`, keeps all content read-only, and reuses the refresh triggers already added for current-section tracking. Treating `maxScrollExtent <= 0` as complete avoids showing a 0% bar for short or empty documents that have nothing left to scroll. A 4px determinate `LinearProgressIndicator` under the app bar follows Material 3 progress-indicator conventions, remains visually subordinate to the section title and actions, and inherits accessible progress-bar semantics without adding a text-heavy HUD.

## Consequences

- While reading a scrollable document, the bar starts at 0% at the top, increases proportionally with vertical scroll offset, and reaches 100% at `maxScrollExtent`.
- Documents that fit without scrolling (including empty-content documents) show 100% once the viewer is ready; loading and error states hide the bar entirely.
- Contents jumps and search-driven scrolling update the bar to the destination's progress; opening or closing the search panel recalculates progress after layout changes, and Retry/new documents restart at 0% until measured.
- Progress is a linear scroll-offset ratio, not a page count or reading-time estimate, and is not per-section progress. Percentages are rounded to whole percent for semantics only.
- Measurement inherits the existing non-virtualized `SingleChildScrollView` and `ScrollController` behavior; a future virtualized reader would need to revise how progress and current sections are derived.
- Metadata-only title rename preserves progress; controller/document-ID replacement resets it. No new dependencies or platform code were added.
- DOCUMENT-016 (ADR-029) later extended the contents sheet to list untitled visible sections with presentation-only fallback labels while leaving the reading-progress calculation, semantics, and refresh behavior unchanged.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed, 69 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r compact`: passed, 246 tests (244 prior + 2 page widget tests for reading progress).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 36 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 14.0s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,470,364 bytes).
- No Android device/emulator was attached (`adb devices -l` was empty), so installation and on-device runtime behavior were not validated.
- `DOCUMENT-015` was committed as `9e2c089` and pushed to `origin/main` (`0f97228..9e2c089`) with explicit user authorization; `ls-remote` confirmed `origin/main` at `9e2c089`. Remote CI through `9e2c089` was not verified.
