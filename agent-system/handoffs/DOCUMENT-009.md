# Handoff — DOCUMENT-009

- Status: completed; committed as `9bb7a6e` and pushed to `origin/main` (`e52a4ee..9bb7a6e`) with explicit user authorization
- Agent/tool: opencode
- Date: 2026-12-25

## Summary

- Added a minimal in-document table of contents to the DOCUMENT-006 paragraph viewer, following `ADR-022`.
- Extended `DocumentViewerPage` with `contentsButtonKey`, `contentsSheetKey`, a per-section `GlobalKey` map, `_openContents()`, `_titledSections()`, and a private `_SectionContentsSheet`.
- When the viewer is `ready` and at least one visible section has a title, the app bar shows an `Icons.toc` action with tooltip "Table of contents". It remains available when the viewer is opened from a retained library card during a stale-refresh error because contents navigation is read-only. Rename/delete gating is unchanged (both still require a ready library), and contents is hidden during viewer loading/error and while a rename/delete mutation shows the existing single app-bar progress indicator.
- Tapping contents opens a Material 3 `showModalBottomSheet<String>` with `showDragHandle: true`, a "Contents" header, and a shrink-wrapped `ListView` of keyed `ListTile`s for titled visible sections in document order (`Icons.notes_outlined`; titles limited to 3 lines). Untitled sections are omitted. Tapping a row pops with the section ID; barrier/back/drag dismissal returns `null` and changes nothing.
- On successful document load, the viewer creates one `GlobalKey` per titled visible section; keys are cleared on reload/controller/document-ID replacement. After selection, `Scrollable.ensureVisible` scrolls the existing `SingleChildScrollView` to the section with `NexorMotion.medium`, `NexorMotion.standard`, and top alignment. Missing/unmounted keys are safely ignored.
- `_ViewerContent` now receives the section-key map and attaches each key to its `_SectionView`; `_SectionView` accepts `super.key`. Loading/error/Retry, empty content, read-only rendering, rename, and delete flows are otherwise unchanged. No domain/model, codec, repository, controller, platform, or dependency changes.
- Tests added: 3 page widget tests in `document_library_page_test.dart`:
  - opens the contents sheet while a pending read blocks actions, lists only titled sections, jumps to the final titled section by scrolling to near the top, and leaves update/delete repository calls empty;
  - hides contents for a document with no titled sections while rename/delete remain visible and content still renders;
  - keeps contents usable while the library is stale, with rename/delete hidden and sheet selection closing back to the viewer.
- Full suite is now 237 tests (153 documents-related).

## Files changed

- `lib/features/documents/presentation/document_viewer_page.dart` (contents keys, section anchors, titled-section filtering, contents sheet, scroll-to-section, action visibility)
- `test/features/documents/presentation/document_library_page_test.dart` (`_openContents`, `_longSection`, 3 table-of-contents widget tests)
- `docs/decisions/ADR-022-titled-section-table-of-contents.md` (new)
- `docs/decisions/ADR-021-local-document-delete-flow.md` (post-push status correction to `e52a4ee`)
- `README.md`
- `docs/ARCHITECTURE.md`
- `docs/ROADMAP.md`
- `docs/TECH_STACK.md`
- `docs/SECURITY.md`
- `docs/DESIGN_SYSTEM.md`
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/NEXT_ACTIONS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/handoffs/DOCUMENT-008.md` (post-push status correction to `e52a4ee`)
- `agent-system/handoffs/DOCUMENT-009.md` (new)
- Repository memory: the user's "continue, commit and push" instruction authorized committing/pushing `DOCUMENT-008` and continuing; `DOCUMENT-008` was committed as `e52a4ee` and pushed to `origin/main` (`5ada3ed..e52a4ee`). `DOCUMENT-009` was subsequently committed as `9bb7a6e` and pushed to `origin/main` (`e52a4ee..9bb7a6e`) with explicit user authorization.

## Decisions

- Adopted `ADR-022`: derive contents from existing visible titled sections; use a Material 3 modal bottom sheet (`showModalBottomSheet`) as a local in-viewer route; keep section anchors with `GlobalKey`s and use `Scrollable.ensureVisible` with existing motion tokens.
- Chose to keep contents available during stale-library refresh because it needs no repository access, while rename/delete stay gated on a ready library. During rename/delete pending states, preserve the existing single progress indicator and hide all actions including contents.
- Kept contents strictly to titled visible sections in document order; no untitled fallback rows, previews, current-section highlighting, in-sheet search, or auto-navigation on open.
- Ignored missing/unmounted section contexts and dismissed sheets rather than throwing or changing scroll position.
- Used a shrink-wrapped `ListView` inside `Flexible` so the bottom sheet sizes to content up to available height.
- Added no new dependencies, router/deep links, persistence, permissions, controller APIs, domain/codec/repository changes, or platform/Kotlin code.

## Validation actually run

- `C:\flutter\bin\dart.bat format --output=none --set-exit-if-changed lib test` — passed, 69 files, 0 changed.
- `C:\flutter\bin\flutter.bat analyze` — passed, "No issues found!".
- `C:\flutter\bin\flutter.bat test -r compact` — passed, 237 tests.
- `C:\flutter\bin\flutter.bat build apk --debug --target-platform android-arm64` — passed in 21.9s; `build/app/outputs/flutter-apk/app-debug.apk` is 100,449,562 bytes.
- `adb devices -l` (via `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`) — no device/emulator attached; installation/on-device run not performed.
- Before this task, `DOCUMENT-008` was pushed to `origin/main` as `e52a4ee`; repository `main` and `origin/main` both pointed at `e52a4ee` when the task began. Remote CI status through `e52a4ee` was not verified.

## Known limitations / blockers

- Contents lists only titled visible sections in document order; untitled sections are omitted, the current section is not highlighted, and there is no preview, filtering, or in-sheet search.
- Selection scrolls within the existing non-virtualized `SingleChildScrollView` via `GlobalKey`/`Scrollable.ensureVisible`. All visible sections remain built in memory; a future virtualized reader would need controller-based anchors. Very large section lists are not separately performance-tested.
- Contents is hidden during viewer loading/error and rename/delete pending states; it is available during stale-library refresh. Rename/delete availability remains unchanged.
- No page navigation, search, zoom/layout controls, annotations, content editing, import/export, AI, cloud sync, router/deep links, or new dependencies. The viewer still loads once per open/Retry and does not live-refresh external storage changes.
- Full library remains in memory; no database/index, migrations, or payload-size limits. No Android device/emulator was attached, so on-device behavior is unvalidated. Remote CI through `e52a4ee` was not verified.
- `DOCUMENT-009` changes were committed as `9bb7a6e` and pushed to `origin/main` (`e52a4ee..9bb7a6e`) with explicit user authorization.

## Documentation and state updated

- Added `docs/decisions/ADR-022-titled-section-table-of-contents.md`.
- Updated `README.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/TECH_STACK.md`, `docs/SECURITY.md`, and `docs/DESIGN_SYSTEM.md` for the table-of-contents flow and current status.
- Updated all `agent-system/state/*` files: recorded `DOCUMENT-008` push at `e52a4ee`, `DOCUMENT-009` complete but uncommitted/unpushed, 237 total tests, build result, contents behavior/limitations, and suggested `DOCUMENT-010`.
- Corrected `agent-system/handoffs/DOCUMENT-008.md` and `docs/decisions/ADR-021-local-document-delete-flow.md` to record the later `DOCUMENT-008` commit/push at `e52a4ee`.

## Remaining work within this task

- None; documentation and state are complete.

## Suggested next task (not authorized)

- `DOCUMENT-010` — Add minimal case-insensitive in-document text search to the paragraph viewer: a Material 3 search field or viewer action, match count, next/previous navigation that scrolls to matching paragraphs, clear/empty-query/no-match states, and unchanged loading/error/rename/delete/table-of-contents behavior; add widget tests for finding/navigating matches and no-match/empty documents. No editing, replace, regex/fuzzy search, cross-document search, AI, cloud sync, import/export, or new dependencies.

**Required final state: STOPPED — waiting for user instruction.**
