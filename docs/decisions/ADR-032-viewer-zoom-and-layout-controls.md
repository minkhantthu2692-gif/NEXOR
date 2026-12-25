# ADR-032: Zoom and layout controls in the viewer

- Status: Accepted
- Date: 2026-12-25
- Related task: DOCUMENT-018

## Context

DOCUMENT-006 (ADR-019) renders a loaded document as a reflowing column of visible sections and paragraphs with a fixed `bodyLarge`/1.5 text style. DOCUMENT-009 through DOCUMENT-017 added contents navigation, search, current-section and current-page tracking, reading progress, and bottom page navigation. Readers had no way to make text larger or smaller, or to see a whole document at once.

The viewer already owns one non-virtualized `SingleChildScrollView`, a `ScrollController`, and per-section/paragraph `GlobalKey` anchors. Zoom can therefore be presentation-only state over the existing scroll view without changing the domain model, persistence, repository, controller, or routing.

## Decision

- Keep zoom state in `DocumentViewerPage`: `_zoom` in `[0.5, 2.0]` (50%–200%) and `_ViewerLayoutMode` (`fitWidth`, `fitHeight`, `custom`). The initial state is `100%` in `fitWidth` mode.
- Apply zoom to the reading content only: `_ViewerContent` wraps the existing `SingleChildScrollView` (still keyed by `contentKey`) in a `MediaQuery` whose `textScaler` multiplies the active platform text scaler by `_zoom`. Text reflows to the reading column at every zoom, so there is no horizontal scrolling and anchors, contents jumps, page jumps, and search scrolling keep working through the existing `Scrollable.ensureVisible` paths. The app bar, search panel, menu, and other chrome are not zoomed.
- Add a presentation-only Material 3 zoom action to the ready viewer app bar, shown with the same visibility rules as the contents action (visible sections exist; hidden while loading/error, for empty content, and while a rename or delete is pending; available in stale-library states because it only changes local view state):
  - `zoomButtonKey = Key('document-viewer-zoom-button')`, `Icons.aspect_ratio`, tooltip `Zoom and layout, NN%`;
  - the button opens a Material 3 `MenuAnchor` containing a `Zoom NN%` header (`zoomPercentKey`), `Zoom out` (`zoomOutButtonKey`, `Icons.zoom_out`), `Zoom in` (`zoomInButtonKey`, `Icons.zoom_in`), a divider, `Fit width` (`fitWidthButtonKey`), and `Fit height` (`fitHeightButtonKey`);
  - `Zoom out` is disabled at 50% and `Zoom in` is disabled at 200%; the active fit option shows a check icon, the other shows a fit icon.
- `Zoom in` / `Zoom out` change `_zoom` by 25 percentage points, clamped to `[50%, 200%]`, and switch the layout mode to `custom`.
- `Fit width` resets to `100%` in `fitWidth` mode. For reflowing text, 100% is the baseline layout where text fills the reading column width without horizontal overflow.
- `Fit height` sets the baseline `100%` layout, measures the content column height (via a `GlobalKey` on the content `Column`) plus the scroll view's vertical padding against the scroll viewport height, and applies `viewportHeight / contentHeight` clamped to `[50%, 100%]` (it never enlarges text). Because gaps and padding do not scale with the text scaler, up to four post-frame iterations then check the actual scroll extent and reduce `_zoom` proportionally if the content still overflows. A document that fits shows a zero scroll extent and complete reading progress.
- Reset zoom to `100%` / `fitWidth` on first load, Retry, and controller/document-ID replacement; title rename keeps the current zoom. Refresh current-section, current-page, and reading-progress state after zoom changes through the existing post-frame refresh.
- Non-goals: pinch/pull gesture zoom, horizontal panning, zoom persisted per document or in settings, page thumbnails or fixed page aspects, PDF layout geometry, layout width or font-family controls, annotations, content editing, import/export/share, AI, cloud sync, router/deep links, or domain/model/codec/repository/controller/platform changes.

## Rationale

Multiplying the platform text scaler keeps text reflowing inside the existing column, so zoom works with the existing section, page, contents, and search anchors without a transform, nested scroll views, or a measured-height render widget. Bounding fit-width at the reflow baseline and fit-height at "shrink to fit, never enlarge" keeps both layout commands deterministic: fit-width always returns to readable, column-filling text, and fit-height always shows the whole document when the minimum zoom allows it. A Material 3 menu keeps the crowded app bar to one extra icon and gives clear, accessible labels and tooltips.

## Consequences

- Zoom affects paragraph text, section titles, document metadata, and the empty-content card; it does not affect app-bar actions, menus, the search panel, or the page-navigation bar.
- Fit-height may choose a non-round percentage (for example 87%) and shrinks text no lower than 50%; very long documents still scroll at 50%.
- Zoom is ephemeral view state: it is lost when the viewer is closed or reloaded, and it is not shared between documents.
- Scrolling to a match, section, or page while zoomed keeps working, but the final scroll offset may change because text reflows at the new scale.
- No repository writes, persistence, logging, network access, new dependencies, or platform/Kotlin changes were added.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed (72 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test -r compact`: passed, 263 tests (259 prior + 4 new zoom/layout widget tests in `test/features/documents/presentation/document_library_page_test.dart`).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 45 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 19.1s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,687,716 bytes, timestamp 12/25/2026 10:28 PM).
- No Android device/emulator was attached (`adb devices -l` was empty), so on-device rendering and touch behavior of the zoom menu were not validated.
