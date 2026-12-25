# ADR-026: Current-section indication in the titled-section contents sheet

- Status: Accepted (extended by ADR-027 for DOCUMENT-014 app-bar current-section indicator, ADR-028 for DOCUMENT-015 reading-progress indicator, ADR-029 for DOCUMENT-016 untitled-section contents entries, and ADR-030 for DOCUMENT-017 bottom page navigation, which shares the nearest-anchor measurement)
- Date: 2026-12-25
- Related task: DOCUMENT-013

## Context

DOCUMENT-009 (ADR-022) adds a read-only Material 3 modal contents sheet that lists only titled visible sections and jumps the paragraph viewer to a selected section. The sheet shows no indication of which listed section the reader is currently viewing, so readers with long documents must remember where they were before reopening the list.

The viewer already renders all visible sections in one non-virtualized `SingleChildScrollView`, keeps a `GlobalKey` per titled visible section, and scrolls to those keys with `Scrollable.ensureVisible`. Indicating the current section only requires observing the existing scroll position and measuring the existing section anchors; it needs no domain, codec, repository, controller, or dependency changes.

## Decision

- Attach one `ScrollController` owned by `DocumentViewerPage` to the existing `SingleChildScrollView` and keep it alongside the existing section `GlobalKey`s:
  - dispose the controller and remove its listener with the viewer;
  - keep the existing `contentKey` on the scroll view and all existing scroll APIs (`Scrollable.ensureVisible` with the existing motion tokens and top alignment) unchanged.
- Track a nullable current-section ID in viewer state:
  - candidate sections are the same titled visible sections listed in the contents sheet, in document order;
  - for each candidate with a mounted, attached, laid-out `RenderBox` inside a `RenderAbstractViewport`, compute its top offset relative to the reading viewport with `viewport.getOffsetToReveal(renderObject, 0.0).offset - scrollController.position.pixels`;
  - choose the candidate with the smallest absolute top distance; ties prefer the later section in document order; fall back to the first titled visible section when no candidate can be measured and to `null` when the viewer is not ready, the scroll controller has no clients, or no titled visible sections exist.
- Refresh the current section when the reading geometry changes:
  - on every scroll-controller notification (user drag/fling, contents jump animation, and programmatic/search scrolling);
  - after a successful document load, once the new content has laid out (post-frame);
  - after a contents selection scroll finishes;
  - after opening or closing the search panel, once the changed viewport has laid out (post-frame).
  - Clear the current-section ID on reload, Retry, and controller/document-ID replacement; keep it stable across metadata-only title rename and while content remains loaded.
- Pass the current-section ID to the contents sheet when it opens:
  - each row sets `ListTile.selected` for the current section and uses Material 3 theme roles `secondaryContainer` for `selectedTileColor` and `onSecondaryContainer` for `selectedColor`;
  - the row's existing `ListTile` semantics (including selected/button state) remain enabled, and every row keeps its existing key, title-only content, `Icons.notes_outlined` leading icon, 3-line limit, and pop-with-section-ID tap behavior;
  - because the modal sheet blocks reading interaction while open, the computed selection is evaluated on open; after a row tap and scroll completes, the next open reflects the newly current section.
- Preserve titles-only contents listing, section jumping, in-document search with occurrence-level counts/navigation and highlighting, title rename, confirmed deletion, loading/error/Retry, empty-content guidance, stale-library availability, read-only behavior, and pending-mutation hiding of actions. Interactions remain presentation-only with no repository writes, persistence, logging, or network access.
- Non-goals: untitled-section entries (later added by DOCUMENT-016; ADR-029), in-sheet search/filter or previews, auto-scrolling on sheet open, live-updating an open sheet, page navigation (later added as bottom page navigation by DOCUMENT-017; ADR-030), zoom/layout controls, annotations, content editing/replace, import/export/share, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

## Rationale

Measuring existing section render boxes against the existing scroll position gives a deterministic current-section result using Flutter's own viewport geometry rather than duplicating offsets or estimating from paragraph heights. Reusing `ListTile.selected` and Material 3 container roles provides the expected selected appearance and semantics without a second selection widget or custom paint. Recomputing only when scroll/viewport geometry changes keeps the viewer read-only and avoids coupling the contents sheet to the document domain or persistence layers.

## Consequences

- The contents sheet now shows which listed titled section is nearest the top of the reading viewport when opened, including immediately after a contents jump or manual scroll.
- Only titled visible sections are candidates, so untitled sections are never marked current; at DOCUMENT-013 completion untitled sections were omitted from the contents list, and DOCUMENT-016 (ADR-029) later listed them with fallback labels while keeping current-section tracking titled-only. If no titled sections exist, no current-section state is computed and the app-bar title remains "Document", even though the contents sheet now lists untitled visible sections.
- The current-section calculation runs on each scroll-controller notification and iterates titled sections using `RenderAbstractViewport.getOffsetToReveal`; this is proportional to titled-section count and relies on the existing non-virtualized `SingleChildScrollView` keeping section render objects alive. A future virtualized reader would need a different measurement approach.
- A section that cannot be measured (for example during initial layout or an unmounted key) is skipped, with a fallback to the first titled section; no error or repository access is introduced.
- Opening the sheet computes the selection once; the sheet does not update while open because the modal barrier prevents reading scroll, and there is no focus auto-scroll or new navigation route.
- Title-only rename changes metadata but not section IDs/titles, so the current-section ID and section keys remain valid across a rename. Reload, Retry, and controller/document-ID replacement clear the ID and rebuild keys.
- No new dependencies or platform code were added.
- DOCUMENT-014 (ADR-027) later reused this tracked current-section state to show the current section title in the viewer app bar, keeping the contents highlight behavior unchanged.
- DOCUMENT-015 (ADR-028) later extended the same scroll/layout refresh to also compute a viewer reading-progress value, without changing the contents highlight behavior.
- DOCUMENT-016 (ADR-029) later listed untitled visible sections in the contents sheet with presentation-only fallback labels while keeping current-section candidates titled-only and the selection styling/semantics unchanged.

## Validation notes

- `dart format --output=none --set-exit-if-changed lib test`: passed, 69 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r compact`: passed, 243 tests (242 prior + 1 page widget test covering current-section highlighting at the top, after contents jumps, after manual scrolling back to the top, selected Material 3 colors, and selected semantics; the existing no-titled-sections contents test remains passing).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 33 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 13.1s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,467,909 bytes).
- No Android device/emulator was attached (`adb devices -l` was empty), so installation and on-device runtime behavior were not validated.
- `git -c http.version=HTTP/1.1 ls-remote origin refs/heads/main` confirmed `origin/main` at `e8c36fa` (`DOCUMENT-012` pushed); remote CI through `e8c36fa` was not verified.
- `DOCUMENT-013` changes were committed and pushed as part of `c7c5e30` (with `DOCUMENT-014`) to `origin/main` with explicit user authorization; remote CI through `c7c5e30` was not verified.
