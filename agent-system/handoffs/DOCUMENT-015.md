# Handoff — DOCUMENT-015

- Status: completed; committed and pushed as `9e2c089` with explicit user authorization
- Agent/tool: opencode
- Date: 2026-12-25

## Summary

- The user's continuation instruction after `DOCUMENT-014` (and the push-status record in `0f97228`) was treated as authorization for the suggested next task, `DOCUMENT-015`.
- Added a slim Material 3 reading-progress indicator under the viewer app bar, following `ADR-028`:
  - added `DocumentViewerPage.readingProgressKey = Key('document-viewer-reading-progress')`;
  - added `_readingProgress` and `_computeReadingProgress()` in `DocumentViewerPage`: returns `0` when not ready/no document/no scroll clients/missing scroll metrics, `1` when `maxScrollExtent <= 0` (non-scrollable or empty content is complete), otherwise `(position.pixels / position.maxScrollExtent).clamp(0.0, 1.0)`;
  - combined progress refresh with the DOCUMENT-013 current-section calculation in `_refreshScrollState`, which calls `setState` when either the current-section ID or progress changes;
  - reset progress to `0` on load success handling, Retry, and controller/document-ID replacement; preserved it across metadata-only title rename;
  - added `_ViewerReadingProgress`, a `PreferredSizeWidget` attached through `AppBar.bottom` only when the viewer is `ready`: height/minHeight `NexorSpacing.xs` (4px), determinate `LinearProgressIndicator`, `value: _readingProgress`, `semanticsLabel: 'Reading progress'`, and whole-percent `semanticsValue` (`NN%`);
  - relied on Flutter's built-in progress-indicator semantics for the progress-bar role and `0`/`100` range; loading/error states have no bottom indicator;
  - preserved the current-section app-bar title, contents highlighting and jumps, search matching/counts/navigation/highlighting, clear/close/no-match states, rename, confirmed deletion, loading/error/Retry, empty-content guidance, stale-library availability, pending-mutation behavior, back navigation, and read-only rendering;
  - no new dependencies, controller APIs, persistence, logging, network access, or platform/Kotlin changes.
- Tests updated in `test/features/documents/presentation/document_library_page_test.dart`:
  - added `_longUntitledSection`, `_scrollReadingProgress`, and `_expectReadingProgress` helpers asserting key, determinate value, 4px minHeight, label, percent value, and semantics (`Reading progress`, percent, min `0`, max `100`, `SemanticsRole.progressBar`);
  - added `tracks reading progress while scrolling, jumping contents, and searching` covering top `0`, contents jumps to `Details` and `Appendix` (increasing positive progress), drag to bottom `1.0`, drag to top `0`, search jumps (`Details paragraph 0` then `Appendix paragraph 0`) and close-search layout refresh, with current-section title and repository no-write assertions;
  - added `tracks reading progress for a document without titled sections` covering untitled long sections, middle scroll progress, bottom `1.0`, top `0`, search navigation, close-search refresh, `Document` fallback title, and absent contents action;
  - extended `opens a read-only document viewer from a card and returns` and `shows a viewer error and retry reloads the document` to assert the indicator is hidden during loading/error and shown when ready;
  - extended `shows empty-content guidance for a document with no text` with semantics enabled, complete progress `1.0`, `maxScrollExtent == 0`, and the `Document` fallback title.

## Files changed

- `lib/features/documents/presentation/document_viewer_page.dart`
- `test/features/documents/presentation/document_library_page_test.dart`
- `docs/decisions/ADR-028-viewer-reading-progress-indicator.md` (new)
- `docs/decisions/ADR-026-current-section-contents-indication.md` (extension note for DOCUMENT-015)
- `docs/decisions/ADR-027-current-section-app-bar-indicator.md` (status/extension note for DOCUMENT-015)
- `README.md`
- `docs/ARCHITECTURE.md`
- `docs/DESIGN_SYSTEM.md`
- `docs/ROADMAP.md`
- `docs/SECURITY.md`
- `docs/TECH_STACK.md`
- `agent-system/handoffs/DOCUMENT-015.md` (new)
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`

## Decisions

- Adopted `ADR-028`: derive determinate reading progress from the existing viewer `ScrollController` rather than adding page-count calculations, controller APIs, or new state owners.
- Treat `maxScrollExtent <= 0` as complete (`1.0`) so short and empty documents show complete progress instead of a misleading 0%.
- Use a 4px determinate Material 3 `LinearProgressIndicator` under the app bar with built-in progress-bar semantics; no visible percentage label, custom painter, animation, or app-bar action.
- Recompute progress on the same scroll/layout refresh triggers as current-section tracking and reset on load/Retry/replacement.
- Kept the DOCUMENT-014 app-bar title, contents highlighting/jumps, search, rename, delete, loading/error/Retry, empty-content, stale-library, and pending-mutation behavior unchanged.
- Non-goals left unimplemented: page navigation/page numbers, section position counters, visible percentage/time-remaining labels, jump-to-percentage, bookmarks, in-sheet search/filter, editing/replace, annotations, import/export/share, AI, cloud sync, router/deep links, new dependencies, and platform/Kotlin changes.

## Validation actually run

- `dart format --output=none --set-exit-if-changed .` — passed, 69 files, 0 changed.
- `flutter analyze` — passed, "No issues found!".
- `flutter test -r compact` — passed, 246 tests (244 prior + 2 new page widget tests; existing loading/retry/empty-content assertions extended).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact` — passed, 36 tests.
- `flutter build apk --debug --target-platform android-arm64` — passed (Gradle task reported 14.0s); `build/app/outputs/flutter-apk/app-debug.apk` is 100,470,364 bytes (timestamp 12/25/2026 5:27:22 PM).
- No Android device/emulator was attached (`adb devices -l` empty); installation and on-device runtime behavior were not validated.
- Baseline `main` and `origin/main` were at `0f97228` before these changes; after explicit user authorization they were committed as `9e2c089` and pushed to `origin/main` (`0f97228..9e2c089`). Remote CI through `9e2c089` was not verified.

## Known limitations / blockers

- Reading progress is a linear ratio of scroll offset to `maxScrollExtent`, not a page count, section position counter, or time-remaining estimate; percentages are rounded to whole percent for semantics only.
- Progress is hidden during loading/error, appears at 0% for scrollable documents at the top and 100% for documents with no scrollable overflow once ready; no visible percentage text or animation exists.
- Progress relies on the existing non-virtualized `SingleChildScrollView`; a future virtualized reader would need a different calculation. A layout change without the existing refresh triggers (for example, an external relayout not caused by load/search panel) may wait for the next scroll or refresh before updating.
- No Android device/emulator was attached; on-device behavior is unvalidated. Remote CI through `9e2c089` was not verified.
- Commit and push were explicitly authorized after this handoff; `DOCUMENT-015` was committed as `9e2c089` and pushed to `origin/main`.

## Documentation and state updated

- Added `docs/decisions/ADR-028-viewer-reading-progress-indicator.md`; marked ADR-026 and ADR-027 as extended by ADR-028.
- Updated `README.md` and `docs/ARCHITECTURE.md` (new DOCUMENT-015 section and overview references), `docs/DESIGN_SYSTEM.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, and `docs/TECH_STACK.md` for the reading-progress bar, semantics, refresh triggers, boundaries, and validation results.
- Updated all `agent-system/state/*` files at handoff time to record `DOCUMENT-015` complete, 246 total tests (162 documents-related), 36 page tests, APK result, limitations, and the suggested next task. After the authorized commit/push, active state, ADR-028, and README files were updated to record `9e2c089` pushed to `origin/main`.

## Post-handoff commit and push

- After this handoff, the user explicitly instructed "commit, push and continue".
- `DOCUMENT-015` was committed as `9e2c089` (`feat: add viewer reading-progress indicator (DOCUMENT-015; ADR-028)`) and pushed to `origin/main` (`0f97228..9e2c089`).
- `git -c http.version=HTTP/1.1 ls-remote origin refs/heads/main` confirmed `origin/main` at `9e2c089`. Remote CI through `9e2c089` was not verified.
- The user's "continue" instruction was treated as authorization for the suggested next task, `DOCUMENT-016`.

## Remaining work within this task

- None; implementation, tests, documentation, state, and handoff are complete. Commit and push were executed as `9e2c089` after explicit user authorization.

## Suggested next task (not authorized)

- `DOCUMENT-016` — Add untitled sections to the viewer's contents sheet with accessible fallback labels: keep titled sections listed in document order, let untitled visible sections be discovered and jumped to as well, preserve current-section highlighting/ties, app-bar current-section title behavior, search counts/navigation/highlighting, reading progress, rename, delete, loading/error/Retry, empty-content, stale-library availability, and pending-mutation behavior, and add widget tests for documents with untitled sections and mixed titled/untitled sections. No page navigation, in-sheet search/filter, editor/replace, import/export, AI, cloud sync, or new dependencies.

**Handoff final state was STOPPED — waiting for user instruction; the subsequent user instruction is tracked in `DOCUMENT-016`.**
