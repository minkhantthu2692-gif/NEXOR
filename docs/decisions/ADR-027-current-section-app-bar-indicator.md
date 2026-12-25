# ADR-027: Current-section reading indicator in the viewer app bar

- Status: Accepted (extended by ADR-028 for DOCUMENT-015 viewer reading-progress indicator; contents listing extended by ADR-029 for DOCUMENT-016 untitled-section entries without changing app-bar behavior; page navigation added separately by ADR-030 for DOCUMENT-017 without changing app-bar behavior)
- Date: 2026-12-25
- Related task: DOCUMENT-014

## Context

DOCUMENT-013 (ADR-026) adds current-section tracking to `DocumentViewerPage` and highlights the matching row in the titled-section contents bottom sheet. The viewer app bar still always reads "Document", so readers must open the contents sheet to see which titled section they are near while reading, scrolling, jumping through the contents, or moving through search results.

The viewer already stores the tracked current-section ID, recomputes it from the scroll position and existing titled visible section anchors, and falls back to the first titled visible section when no section can be measured. Surfacing that state in the app bar needs no new tracking, controller, persistence, or dependency changes.

## Decision

- Reuse the DOCUMENT-013 current-section state to title the viewer app bar:
  - when the viewer is `ready`, titled visible sections exist, and the tracked current-section ID matches a titled visible section, show that section's title;
  - before the first measurement resolves, fall back to the first titled visible section (matching the current-section computation's fallback);
  - when the viewer is loading/error or the document has no titled visible sections, keep the existing "Document" title.
- Render the title as a single-line `Text` with `maxLines: 1`, `TextOverflow.ellipsis`, and a stable key `DocumentViewerPage.currentSectionTitleKey`:
  - when showing a section title, give the text the semantics label `Current section: <title>` so screen readers convey that the app-bar title is the current reading section;
  - for the fallback "Document" title, leave the default semantics unchanged;
  - do not add a tooltip, live-region announcement, progress bar, or animation; the title updates through the existing `setState` from DOCUMENT-013 when the current section changes.
- Preserve all existing behavior:
  - current-section tracking/highlighting in the contents sheet, contents jump scrolling and motion, titles-only listing at this task's completion (later extended to untitled visible sections by DOCUMENT-016; ADR-029), and section `GlobalKey`/`Scrollable.ensureVisible` anchors;
  - in-document search matching, occurrence counts/navigation, highlighting, and clear/close/no-match states;
  - title rename, confirmed deletion, loading/error/Retry, empty-content guidance, read-only viewer behavior, stale-library availability, and pending-mutation hiding of actions;
  - existing app-bar actions, keys, and the document title rendered in the reading content.
- Keep the change presentation-only: no repository writes, persistence, logging, network access, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.
- Non-goals: reading-progress bars or percentages (later added by DOCUMENT-015; ADR-028), section position counters, animated title transitions, tapping the title to open contents, auto-scroll, untitled-section contents entries (later added by DOCUMENT-016; ADR-029), in-sheet search/filter, page navigation (later added as bottom page navigation by DOCUMENT-017; ADR-030), zoom/layout controls, annotations, content editing/replace, import/export/share, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

## Rationale

The viewer already computes and maintains the current section for the contents sheet. Reusing that state for the app-bar title makes the reading location continuously visible during normal reading, contents jumps, and search navigation with no extra layout measurement or listeners. A single-line ellipsized title handles narrow app bars with several actions, and a semantics label keeps the meaning clear without adding visual clutter or noisy live-region announcements. Keeping the "Document" fallback avoids changing app-bar behavior for loading/error states and documents without titled sections.

## Consequences

- While reading a document with titled visible sections, the app-bar title follows the titled section nearest the reading viewport top, updating on scroll, contents jumps, and search-driven scrolling.
- Documents with no titled visible sections, viewer loading, and viewer error states continue to show "Document".
- App-bar titles are truncated with an ellipsis on narrow widths when a section title is long; the full section title remains available in the reading content and contents sheet.
- The indicator inherits DOCUMENT-013's limitations: only titled visible sections are candidates, measurement occurs on scroll/layout refreshes over the non-virtualized scroll view, and an untitled section at the viewport top is represented by whichever titled section is nearest.
- Because the indicator is derived from state that is only recomputed when scroll/viewport geometry changes, title changes from metadata-only rename do not disturb it, and reload/Retry/controller or document-ID replacement falls back to the loading title until the new document is ready.
- No new dependencies or platform code were added.
- DOCUMENT-015 (ADR-028) later added a reading-progress bar under the same ready app bar while leaving the current-section title, actions, and refresh behavior unchanged.
- DOCUMENT-016 (ADR-029) later extended the contents sheet to list untitled visible sections with fallback labels; the app-bar current-section title still considers only titled visible sections and still falls back to "Document" for all-untitled documents.

## Validation notes

- `dart format --output=none --set-exit-if-changed lib test`: passed, 69 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r compact`: passed, 244 tests (243 prior + 1 page widget test covering the app-bar indicator at the top, after contents jumps, after manual scrolling, after search-driven scrolling, its semantics label, and contents highlighting after search; the existing no-titled-sections test was extended to assert the "Document" fallback).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 34 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 13.8s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,468,672 bytes).
- No Android device/emulator was attached (`adb devices -l` was empty), so installation and on-device runtime behavior were not validated.
- `git -c http.version=HTTP/1.1 ls-remote origin refs/heads/main` previously confirmed `origin/main` at `e8c36fa` (`DOCUMENT-012` pushed); remote CI through `e8c36fa` was not verified.
- `DOCUMENT-013` and `DOCUMENT-014` changes were committed as `c7c5e30` and pushed to `origin/main` with explicit user authorization; `ls-remote` confirmed `origin/main` at `c7c5e30`; remote CI through `c7c5e30` was not verified. The follow-up status commit `0f97228` records that push state; remote CI through `0f97228` was not verified.
