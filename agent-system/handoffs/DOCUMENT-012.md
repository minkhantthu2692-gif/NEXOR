# Handoff — DOCUMENT-012

- Status: completed and pushed as `e8c36fa` with separate user authorization
- Agent/tool: opencode
- Date: 2026-12-25

## Summary

- The user supplied a quick-start resume guide and then instructed "do it all step by steps", authorizing validation and completion of the existing uncommitted `DOCUMENT-012` work.
- Verified the actual repository state first: `HEAD` and `origin/main` both point at `68810ab` (`DOCUMENT-011`), correcting stale state text that still called `DOCUMENT-011` uncommitted. The working tree already contained the `DOCUMENT-012` implementation, tests, ADR-025, and doc updates.
- Added minimal occurrence-level match counting and previous/next navigation to the existing read-only in-document paragraph search in `DocumentViewerPage`, following `ADR-025`:
  - replaced the matched-paragraph-ID list with an ordered occurrence list;
  - counted each highlighted non-overlapping occurrence across visible paragraphs;
  - moved previous/next by one occurrence with wrap-around;
  - emphasized only the current occurrence;
  - preserved paragraph-anchor scrolling, original casing, and all clear/close/no-match/loading/pending-mutation states.
- `_SearchOccurrence` records `paragraphId` and `rangeIndex`; `_findSearchOccurrences` walks `_visibleParagraphs` in document order and emits one entry per range returned by the existing `_findSearchMatchRanges`, keeping the DOCUMENT-010 lowercase substring predicate unchanged.
- `_searchOccurrences` replaces `_searchMatches` everywhere: query change, previous/next movement, status text, `hasMatches`, clear, close, loading/retry, and controller/document reset.
- Status text now reports the current occurrence and total occurrences (e.g. `"2 of 4 matches"`, `"1 of 1 match"`), and previous/next are enabled whenever the occurrence list is non-empty.
- `_currentSearchOccurrence` is passed through `_ViewerContent` and `_SectionView` to `_ParagraphView` as `currentMatchRangeIndex` only for the paragraph owning the current occurrence. Only that span uses `primaryContainer`/`onPrimaryContainer` with `FontWeight.w600`; every other highlighted occurrence, including others in the same paragraph, uses `secondaryContainer`/`onSecondaryContainer` with regular weight.
- Scrolling still targets each occurrence's paragraph via the existing per-paragraph `GlobalKey`s and `Scrollable.ensureVisible` (`NexorMotion.fast`/`standard`, top alignment), so moving between occurrences in the same paragraph may leave scroll position unchanged.
- Search remains read-only, ephemeral, presentation-only, and free of repository writes; empty-content guidance, contents, rename, delete, loading/error/Retry, stale-library availability, and pending-mutation visibility behavior are preserved.
- Tests updated and added in `test/features/documents/presentation/document_library_page_test.dart`:
  - updated `highlights every occurrence and emphasizes the current occurrence` (formerly the DOCUMENT-011 highlighting test) to assert occurrence-level totals (`1 of 3`, `2 of 3`, `3 of 3 matches`) and movement of the single current-occurrence emphasis within and across paragraphs, plus wrap-around and clear/close resets;
  - added `counts occurrences and moves through them with wrap-around scrolling` covering multiple occurrences in one paragraph, paragraph-anchor scrolling across sections, next wrap from last to first, previous wrap from first to last, clear without scroll change or navigation, close, and no repository writes;
  - existing no-match/empty-query and no-paragraph-text search tests continue to pass.

## Files changed

- `lib/features/documents/presentation/document_viewer_page.dart`
- `test/features/documents/presentation/document_library_page_test.dart`
- `docs/decisions/ADR-025-in-document-occurrence-navigation.md` (new)
- `docs/decisions/ADR-023-in-document-paragraph-search.md` (extended by ADR-025; push status recorded)
- `docs/decisions/ADR-024-in-document-match-highlighting.md` (extended by ADR-025; push status recorded)
- `README.md` (feature status and CI commit reference)
- `docs/ARCHITECTURE.md`
- `docs/DESIGN_SYSTEM.md`
- `docs/ROADMAP.md`
- `docs/SECURITY.md`
- `docs/TECH_STACK.md`
- `agent-system/handoffs/DOCUMENT-011.md` (post-push status at `68810ab`)
- `agent-system/handoffs/DOCUMENT-012.md` (new)
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`

## Decisions

- Adopted `ADR-025`: occurrence-level counting/navigation over the already-loaded document.
- Preserved the DOCUMENT-010 matching model and DOCUMENT-011 highlight spans; each highlighted non-overlapping literal occurrence is now its own count and previous/next stop.
- Kept paragraph-level scroll anchors so no per-occurrence measurement, inline widgets, or virtualization changes were introduced.
- Emphasized only the current occurrence with Material 3 theme roles (`primaryContainer`/`onPrimaryContainer` plus `FontWeight.w600`); all other occurrences use `secondaryContainer`/`onSecondaryContainer` and regular weight.
- Did not add scrolling to the exact inline position of an occurrence within a paragraph, editing/replace, regex/fuzzy/diacritic search, metadata/title/section-heading/cross-document search, annotations, share/import/export, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

## Validation actually run

- `C:\flutter\bin\dart.bat format --output=none --set-exit-if-changed lib test` — passed, 69 files, 0 changed.
- `C:\flutter\bin\flutter.bat analyze` — passed, "No issues found!" (ran in 2.3s).
- `C:\flutter\bin\flutter.bat test -r compact` — passed, 242 tests.
- `C:\flutter\bin\flutter.bat test test/features/documents/presentation/document_library_page_test.dart -r compact` — passed, 32 tests.
- `C:\flutter\bin\flutter.bat build apk --debug --target-platform android-arm64` — passed in 5.1s; `build/app/outputs/flutter-apk/app-debug.apk` is 100,464,750 bytes.
- `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe devices -l` — no device/emulator attached; installation/on-device run not performed.
- `git -c http.version=HTTP/1.1 ls-remote origin refs/heads/main` — confirmed `origin/main` at `68810ab` (`DOCUMENT-011`); remote CI through `68810ab` was not verified.

## Known limitations / blockers

- Status totals and previous/next stops equal highlighted occurrences across visible paragraphs, but scroll targets remain paragraph anchors; moving between occurrences in the same paragraph does not scroll to the exact inline occurrence position and may not change scroll position.
- Highlighting/search covers visible non-empty paragraph text only; metadata, document title, section headings, and empty paragraphs are not searched. No regex/fuzzy matching, diacritic normalization, locale-specific case folding, or cross-document search.
- The search panel remains fixed above the non-virtualized `SingleChildScrollView`; an already-open read-only panel remains mounted if a rename/delete starts.
- No Android device/emulator was attached; on-device runtime behavior is unvalidated. Remote CI through `68810ab` was not verified.
- `DOCUMENT-012` changes, including this handoff, were later committed as `e8c36fa` and pushed to `origin/main` with explicit user authorization; see `agent-system/handoffs/DOCUMENT-013.md` for the subsequent task.

## Documentation and state updated

- Added `docs/decisions/ADR-025-in-document-occurrence-navigation.md`.
- Extended `docs/decisions/ADR-023-in-document-paragraph-search.md` and `docs/decisions/ADR-024-in-document-match-highlighting.md`, recording `DOCUMENT-011` at `68810ab` and `DOCUMENT-012` occurrence-level behavior.
- Updated `README.md`, `docs/ARCHITECTURE.md` (new DOCUMENT-012 section), `docs/DESIGN_SYSTEM.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, and `docs/TECH_STACK.md` for occurrence-level counting/navigation/emphasis, theme roles, accessibility, boundaries, status, and test/build results.
- Updated `agent-system/handoffs/DOCUMENT-011.md` to record its commit/push at `68810ab`; added this handoff.
- Updated all `agent-system/state/*` files: recorded `DOCUMENT-011` pushed at `68810ab`, `DOCUMENT-012` complete but uncommitted/unpushed, 242 total tests (158 documents-related), APK result, occurrence-level search behavior/limitations, and suggested `DOCUMENT-013`.

## Post-handoff push

- After this handoff, the user authorized the commit/push and continuation: `DOCUMENT-012` was committed as `e8c36fa` (`feat: add DOCUMENT-012 occurrence-level search counts and navigation (ADR-025)`) and pushed to `origin/main` (`68810ab..e8c36fa`). Remote CI through `e8c36fa` was not verified. `DOCUMENT-013` and `DOCUMENT-014` were then completed, committed together as `c7c5e30`, and pushed to `origin/main` with explicit user authorization.

## Remaining work within this task

- None; implementation, tests, documentation, state, and handoff are complete. Commit and push were not authorized and remain pending.

## Suggested next task (not authorized)

- `DOCUMENT-013` — Add current-section indication to the in-viewer titled-section table of contents: track the section nearest the top of the reading viewport while scrolling and after contents jumps, highlight its row in the contents bottom sheet with Material 3 selected styling and semantics, and preserve titles-only listing, in-document search, rename, delete, loading, and pending-mutation behavior; add widget tests for current-section indication and no-titled-sections documents. No page navigation, in-sheet search/filter, editor, replace, import/export, AI, cloud sync, or new dependencies.

**Required final state: STOPPED — waiting for user instruction.**
