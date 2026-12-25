# Handoff — DOCUMENT-017

- Status: implementation, tests, documentation, and state completed; **uncommitted and unpushed** — no commit/push authorization was given
- Agent/tool: opencode
- Date: 2026-12-25

## Summary

- The user explicitly authorized `DOCUMENT-017` via a question selection: add page navigation to the viewer using the existing `DocumentPage` model, with tests and documentation.
- Added scroll-based page navigation to `DocumentViewerPage` over the existing continuous, non-virtualized paragraph viewer:
  - derives navigable targets from declared `Document.pages` in document order, pairing each page with the first visible paragraph whose `pageId` matches; declared pages without visible linked paragraphs are skipped and display positions number only navigable targets;
  - shows a fixed Material 3 bottom navigation bar only when the ready viewer has more than one navigable target; hides it when pages are absent/unlinked, fewer than two navigable pages exist, or the viewer is loading/error;
  - adds `pageNavigationBarKey`, `pageIndicatorKey`, `previousPageButtonKey`, and `nextPageButtonKey`;
  - previous/next chevron `IconButton`s use tooltips `Previous page`/`Next page`, are disabled at boundaries, and scroll the target page's first visible paragraph anchor with `Scrollable.ensureVisible` (`NexorMotion.medium`/`standard`, top alignment);
  - the centered indicator uses `titleSmall` for the page label (or generated `Page X of N` when unlabeled) and adds a secondary `bodySmall`/`onSurfaceVariant` `Page X of N` line for labeled pages, with `MergeSemantics` and ellipsis;
  - current-page tracking uses the nearest navigable page anchor to the viewport top (ties prefer the later page, fallback first navigable page), preserving a pending target during jump animation and sharing the extracted nearest-anchor measurement with current-section tracking;
  - resets page state on reload/Retry/controller/document-ID replacement and refreshes it with current-section/reading-progress state on existing scroll/layout triggers;
  - the bar remains available during retained-card stale-library states because it only scrolls loaded content; contents, current-section/app-bar, reading progress, search, rename/delete, and read-only behavior are preserved;
  - presentation-only: no repository writes, persistence, new dependencies, logging, network access, or platform/Kotlin changes.
- Added three widget tests and a no-page assertion in the existing viewer test:
  - `navigates declared pages and tracks the current page while scrolling and searching` (three targets with labeled and unlabeled pages; tooltips/boundary states; jumps; current section/progress; drag reset; search jump; no writes);
  - `hides page navigation when pages have no visible linked content or fewer than two navigable pages`;
  - `keeps page navigation when the library is stale`;
  - existing basic viewer test now asserts the bar is absent when there are no pages.

## Files changed

Uncommitted working-tree changes:

- `lib/features/documents/presentation/document_viewer_page.dart`
- `test/features/documents/presentation/document_library_page_test.dart`
- `docs/decisions/ADR-030-page-navigation-in-the-viewer.md` (new)
- `docs/decisions/ADR-019-read-only-document-viewer.md` (extension note)
- `docs/decisions/ADR-022-titled-section-table-of-contents.md` (extension note)
- `docs/decisions/ADR-026-current-section-contents-indication.md` (extension note)
- `docs/decisions/ADR-027-current-section-app-bar-indicator.md` (extension note)
- `docs/decisions/ADR-028-viewer-reading-progress-indicator.md` (extension note)
- `docs/decisions/ADR-029-untitled-section-contents-entries.md` (extension note)
- `README.md`
- `docs/ARCHITECTURE.md`
- `docs/DESIGN_SYSTEM.md`
- `docs/ROADMAP.md`
- `docs/SECURITY.md`
- `docs/TECH_STACK.md`
- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`
- `agent-system/handoffs/DOCUMENT-017.md` (new; this file)

`quick-start-prompt.md` was intentionally not refreshed because `main`/`origin/main` remain at `ca815b4` and there is no new commit to record.

## Decisions

- Adopted `ADR-030`: keep the continuous paragraph scroll and add bottom page navigation by scrolling to each navigable page's first visible paragraph anchor.
- Only declared pages with visible page-linked paragraphs are navigable; display positions renumber the included targets and no placeholder page is invented.
- Show the bar only when more than one navigable target exists; keep it independent of rename/delete gating and available in stale-library states because it makes no repository access.
- Use page labels when present with a `Page X of N` position line; otherwise use `Page X of N` as the primary label. Labels/positions are presentation-only.
- Share nearest-anchor geometry between section and page tracking, preserving existing title-only section/app-bar semantics and nearest-distance tie behavior.
- Non-goals left unimplemented: pixel-accurate pagination, page thumbnails, go-to-page input, separate page screens/filtering, source-file page numbers, bookmarks, zoom/layout controls, in-sheet search/filter, content editing/replace, annotations, import/export/share, AI, cloud sync, router/deep links, new dependencies, and domain/model/codec/repository/controller/platform/Kotlin changes.

## Validation actually run

- `dart format --output=none --set-exit-if-changed .` — passed, 69 files, 0 changed.
- `flutter analyze` — passed, `No issues found!`.
- `flutter test -r compact` — passed, 251 tests (248 prior + 3 new page widget tests).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact` — passed, 41 tests.
- `flutter build apk --debug --target-platform android-arm64` — passed (Gradle task reported 15.3s); `build/app/outputs/flutter-apk/app-debug.apk` is 100,477,763 bytes (timestamp 12/25/2026 8:49:54 PM).
- No Android device/emulator was attached (`adb devices -l` empty); installation and on-device runtime behavior were not validated.
- Remote CI through `ca815b4` was not verified in this environment.
- `DOCUMENT-017` was not committed or pushed; no commit/push authorization was given.

## Known limitations / blockers

- Page navigation is a continuous-scroll aid, not paginated layout or pixel-accurate page rendering; pages without visible linked paragraphs are skipped, and page positions/labels are presentation-only.
- No go-to-page input, thumbnails, page preview/filtering, source-file page numbering, bookmarks, or per-page virtualization; tracking relies on the existing non-virtualized scroll view keeping paragraph anchors built.
- Page labels are not unique and are not persisted; unlabeled pages show `Page X of N`.
- The bar stays available during stale-library states and rename/delete pending, and hides during loading/error or when fewer than two navigable pages exist.
- No Android device/emulator was attached; on-device behavior is unvalidated. Remote CI through `ca815b4` was not verified.
- All `DOCUMENT-017` changes are uncommitted/unpushed in the working tree (`main`/`origin/main` at `ca815b4`) and require explicit user authorization to commit/push.

## Documentation and state updated

- Added `ADR-030-page-navigation-in-the-viewer.md`; marked ADR-019, ADR-022, ADR-026, ADR-027, ADR-028, and ADR-029 with extension notes for `DOCUMENT-017`.
- Updated `README.md`, `docs/ARCHITECTURE.md` (new bottom page-navigation section plus overview references), `docs/DESIGN_SYSTEM.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, and `docs/TECH_STACK.md`.
- Updated `CURRENT_TASK.md`, `ACTIVE_TASKS.md`, `CURRENT_PHASE.md`, `PROJECT_STATE.md`, `BLOCKERS.md`, and `NEXT_ACTIONS.md` to record `DOCUMENT-017` completion as uncommitted/unpushed work, validation results, commit baseline `ca815b4`, and no newly authorized task.
- Added this `DOCUMENT-017.md` handoff; `quick-start-prompt.md` remains at the `ca815b4` baseline.

## Remaining work within this task

- None for implementation, tests, ADR-030, docs, state, or handoff in the working tree.
- Commit/push of `DOCUMENT-017` requires explicit user authorization. If/when authorized, refresh `quick-start-prompt.md` and state commit/push records as part of that follow-up.

## Suggested next task (not authorized)

- Ask the user to review the uncommitted `DOCUMENT-017` changes and explicitly authorize commit/push and/or name the next single task. Remaining roadmap areas include deep links/router, zoom/layout controls, annotations, content editing, and import/export; none is authorized here.

**Required final state: STOPPED — waiting for user instruction.**
