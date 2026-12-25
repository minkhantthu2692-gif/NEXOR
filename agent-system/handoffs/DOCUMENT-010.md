# Handoff — DOCUMENT-010

- Status: completed; committed as `dd67a5b` and pushed to `origin/main` (`9bb7a6e..dd67a5b`) with explicit user authorization
- Agent/tool: opencode
- Date: 2026-12-25

## Summary

- Added minimal case-insensitive in-document paragraph search to the DOCUMENT-006 paragraph viewer, following `ADR-023`.
- Extended `DocumentViewerPage` with `searchButtonKey`, `searchFieldKey`, `searchClearButtonKey`, `searchPreviousButtonKey`, `searchNextButtonKey`, `searchStatusKey`, a per-paragraph `GlobalKey` map, search state, a Material 3 search panel, and read-only scrolling to matching paragraphs.
- When the viewer is `ready` and at least one visible paragraph with non-empty runs exists, the app bar shows an `Icons.search` action (selected icon `Icons.close`, tooltip "Search document"/"Close search"). It remains available during a stale-library refresh because search is presentation-only; it is hidden during viewer loading/error and while rename/delete is pending (the existing single progress indicator remains), and for documents with no paragraph text.
- Tapping the action toggles a fixed `_ViewerSearchPanel` above the reading column. The panel uses a Material 3 `SearchBar` (hint "Search document", clear `IconButton` when text exists), a live status row, and previous/next `IconButton`s. Status is "Type to search this document" for an empty/whitespace query, "No matches" when nothing matches, or "current of total match/matches". Previous/next are disabled without matches.
- Search trims the query and performs lowercase substring matching over each visible paragraph's joined `TextRun.text`, in document order. Each matching paragraph counts as one match; metadata, title, section titles, and empty paragraphs are not searched. It does not support regex, fuzzy matching, diacritic normalization, or occurrence-level counting.
- Changing a non-empty query resets to the first match and scrolls to it after a frame. Previous/next move by one match and wrap around. Per-paragraph `GlobalKey`s are created on successful load, cleared/replaced on reload or controller/document-ID changes, and used with `Scrollable.ensureVisible` (`NexorMotion.fast`, `NexorMotion.standard`, alignment 0); missing/unmounted keys are ignored.
- Clearing the query resets matches and disables navigation without scrolling or closing the panel. Closing/resetting/retrying clears the query and state. Searches make no repository writes; loading/error/Retry, empty content, read-only rendering, rename, deletion, and titled-section contents behavior are preserved.
- Added `_ParagraphView` with the paragraph `GlobalKey` and retained the existing `document-viewer-paragraph-<id>` value key. Added `paragraphKeys` plumbing through `_ViewerContent`/`_SectionView`, plus `_visibleParagraphs`/`_paragraphText` helpers.
- Added 3 page widget tests in `document_library_page_test.dart`:
  - case-insensitive search, match count, next/previous wrap-around scrolling, clear without scroll change, close/reset, no repository mutations;
  - empty-query/whitespace and no-match states, disabled navigation, content unchanged, clear and close;
  - hiding search for a document with no paragraph text while rename/delete remain available and empty-content guidance renders.
- Extended existing pending-read/TOC, stale-library, rename-pending, and delete-pending assertions for search action visibility. Full suite is now 240 tests (156 documents-related).

## Files changed

- `lib/features/documents/presentation/document_viewer_page.dart`
- `test/features/documents/presentation/document_library_page_test.dart`
- `docs/decisions/ADR-023-in-document-paragraph-search.md` (new)
- `docs/decisions/ADR-022-titled-section-table-of-contents.md` (post-push status correction to `9bb7a6e`)
- `agent-system/handoffs/DOCUMENT-009.md` (post-push status correction to `9bb7a6e`)
- `README.md`
- `docs/ARCHITECTURE.md`
- `docs/DESIGN_SYSTEM.md`
- `docs/ROADMAP.md`
- `docs/SECURITY.md`
- `docs/TECH_STACK.md`
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`
- `agent-system/handoffs/DOCUMENT-010.md` (new)

## Decisions

- Adopted `ADR-023`: a fixed Material 3 `SearchBar` panel toggled from the viewer app bar; plain trimmed lowercase substring matching on visible non-empty paragraphs; one match per paragraph; wrap-around previous/next; per-paragraph `GlobalKey`s with post-frame `Scrollable.ensureVisible` (`NexorMotion.fast`/`standard`, top alignment).
- Kept search available during stale-library refresh because it reads only the already-loaded document; kept it hidden during loading/error, pending mutations, and docs without paragraph text.
- Kept clear separate from close: clear empties query/matches without scrolling and keeps panel open; close/reset/retry clears search and hides the panel.
- Kept metadata, document title, section titles, and empty paragraphs out of search, and added no highlighting, occurrence-level counts, editing, replace, regex/fuzzy search, cross-document search, new dependencies, routing, persistence, permissions, or platform/Kotlin code.
- Updated stale prior-task state from the newly authorized completed DOCUMENT-009 push (`9bb7a6e`) and recorded DOCUMENT-010 as complete but uncommitted/unpushed at handoff time.

## Validation actually run

- `C:\flutter\bin\dart.bat format --output=none --set-exit-if-changed lib test` — passed, 69 files, 0 changed.
- `C:\flutter\bin\flutter.bat analyze` — passed, "No issues found!".
- `C:\flutter\bin\flutter.bat test -r compact` — passed, 240 tests.
- `C:\flutter\bin\flutter.bat test test/features/documents/presentation/document_library_page_test.dart -r compact` — passed, 30 tests.
- `C:\flutter\bin\flutter.bat build apk --debug --target-platform android-arm64` — passed in 21.9s; `build/app/outputs/flutter-apk/app-debug.apk` is 100,459,524 bytes.
- `adb devices -l` (via `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`) — no device/emulator attached; installation/on-device run not performed.
- `git diff --check` — passed.
- `main` and `origin/main` both pointed at `9bb7a6e` when this task began; remote CI through `9bb7a6e` was not verified.

## Known limitations / blockers

- Search is paragraph-level: a paragraph containing the query multiple times counts once; no occurrence-level count, match text highlighting, or active-match styling.
- Search covers visible non-empty paragraph text only; no metadata/title/section-title/empty-paragraph matches, regex/fuzzy matching, diacritic normalization, or cross-document search.
- Search action is hidden with no paragraph text, during viewer loading/error, and during pending rename/delete; it remains available during stale-library refresh. An already-open search panel stays mounted (read-only) if a rename/delete starts.
- The search panel sits above the existing non-virtualized `SingleChildScrollView`; all visible paragraphs remain built. Scrolls use per-paragraph `GlobalKey`s and `Scrollable.ensureVisible` `NexorMotion.fast`/`standard`.
- No content editing, page navigation, match highlighting, zoom/layout controls, annotations, import/export/share, AI, cloud sync, router/deep links, database/index, or payload-size limits.
- No Android device/emulator was attached; on-device behavior is unvalidated. Remote CI through `9bb7a6e` was not verified.
- After handoff, the user authorized "continue, commit and push": `DOCUMENT-010` was committed as `dd67a5b` (`feat: add in-document paragraph search (DOCUMENT-010)`) and pushed to `origin/main` (`9bb7a6e..dd67a5b`). Remote CI through `dd67a5b` was not verified.

## Documentation and state updated

- Added `docs/decisions/ADR-023-in-document-paragraph-search.md`.
- Updated `README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_SYSTEM.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, and `docs/TECH_STACK.md` for paragraph search behavior, UI, security boundary, test counts, and status.
- Updated all `agent-system/state/*` files: recorded DOCUMENT-009 push at `9bb7a6e`, DOCUMENT-010 complete but uncommitted/unpushed at handoff time, 240 total tests (156 documents-related), APK result, search behavior/limitations, and suggested `DOCUMENT-011`. After the later authorized push, state records were updated to show `DOCUMENT-010` at `dd67a5b`.
- Corrected `docs/decisions/ADR-022-titled-section-table-of-contents.md` and `agent-system/handoffs/DOCUMENT-009.md` to record the authorized `9bb7a6e` commit/push.

## Remaining work within this task

- None; documentation and state are complete.

## Suggested next task (not authorized)

- `DOCUMENT-011` — Add minimal read-only match highlighting to the in-document paragraph search: emphasize the current matching paragraph or matched text, preserve the existing case-insensitive match count, wrap-around navigation, clear/empty/no-match states, contents, rename, delete, and loading behavior; add widget tests for active-match emphasis/clearing and no-match/empty documents. No editing, replace, regex/fuzzy search, section-title/metadata search, cross-document search, AI, cloud sync, import/export, or new dependencies.

**Required final state: STOPPED — waiting for user instruction.**
