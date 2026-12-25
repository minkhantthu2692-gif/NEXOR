# ADR-023: Minimal case-insensitive in-document paragraph search

- Status: Accepted (extended by ADR-024 for DOCUMENT-011 match highlighting and ADR-025 for DOCUMENT-012 occurrence-level counting/navigation)
- Date: 2026-12-25
- Related task: DOCUMENT-010

## Context

DOCUMENT-006 delivers a read-only paragraph viewer, DOCUMENT-009 adds titled-section navigation, and DOCUMENT-010 needs a small way to find text within the already loaded document without adding editing, replace, regex/fuzzy search, cross-document search, persistence, or new dependencies. The viewer already exposes every visible non-empty paragraph through `_visibleSections` and a single `SingleChildScrollView`, so a presentation-only search can operate on the same rendered paragraph text and scroll targets.

## Decision

- Add a Material 3 app-bar search action on `DocumentViewerPage`:
  - icon `Icons.search` (selected icon `Icons.close`), tooltip "Search document" / "Close search", key `searchButtonKey`;
  - shown when the viewer is `ready` and at least one visible paragraph with non-empty runs exists, including during a stale-library refresh because search needs no repository access;
  - hidden during viewer loading/error, while a rename or delete mutation is pending (preserving the existing single progress indicator), and when the document has no visible paragraph text.
- Tapping the action toggles a fixed search panel above the reading column:
  - Material 3 `SearchBar` (`searchFieldKey`) with hint "Search document", search icon, focus request on open, and a conditional clear icon (`searchClearButtonKey`, tooltip "Clear search");
  - a live status row (`searchStatusKey`) with `"Type to search this document"` for an empty/whitespace query, `"No matches"` when nothing matches, or `"<current> of <total> match"`/`"matches"` otherwise;
  - previous/next `IconButton`s (`searchPreviousButtonKey`, `searchNextButtonKey`, tooltips "Previous match"/"Next match") disabled when there are no matches;
  - surface/outlineVariant panel styling and `Semantics(liveRegion: true)` for the status.
- Search semantics:
  - trim the query; an empty/whitespace-only query is inactive;
  - match case-insensitively with plain substring `contains` over each visible paragraph's joined `TextRun.text`, in document order;
  - count each matching paragraph as one match; do not search document metadata, document title, section titles, or empty/empty-run paragraphs;
  - no editing, replacement, regex, fuzzy matching, diacritic normalization, or cross-document search.
- Navigation semantics:
  - changing a non-empty query resets to the first match and scrolls to it; previous/next move by one match and wrap around at both ends;
  - create one `GlobalKey` per visible paragraph on successful load, clear/replace keys on reload or controller/document-ID replacement, and use these paragraph keys as scroll targets;
  - scroll via `Scrollable.ensureVisible` after the frame with `NexorMotion.fast`, `NexorMotion.standard`, and `alignment: 0`; ignore missing/unmounted keys;
  - clearing the query resets matches and disables navigation without scrolling or closing the panel; closing/reset/retry clears the query and hides the panel.
- Preserve loading/error/Retry, empty-content rendering, read-only paragraph content, rename, confirmed deletion, and titled-section contents behavior. Keep the search read-only with no repository writes; no domain, codec, repository, controller, platform, or dependency changes.
- Non-goals for DOCUMENT-010: editing/replace, regex/fuzzy search, diacritic/case-folding normalization, section-title/metadata search, cross-document search, AI, cloud sync, import/export, new dependencies, or platform/Kotlin changes. Match highlighting was originally out of scope and was later added by DOCUMENT-011 (ADR-024); occurrence-level counts/navigation were also originally out of scope and were later added by DOCUMENT-012 (ADR-025) without changing the matching predicate.

## Rationale

A paragraph-level substring search is small, deterministic, and independent of repository or model changes. Paragraph anchors reuse the existing rendered `SingleChildScrollView` and Material motion tokens, matching the contents-navigation approach from ADR-022. Showing the search action during stale-library states is honest because the loaded document text is already available locally; rename/delete remain gated by the ready-library requirement. Counting matching paragraphs keeps the next/previous navigation aligned with the scroll targets and avoids multiple no-op stops for repeated terms inside one paragraph.

## Consequences

- Search is local-only and ephemeral; queries, matches, and current index are never persisted, logged, or sent anywhere.
- At DOCUMENT-010 completion, a paragraph containing the query multiple times counted as one match and only the paragraph was brought into view; DOCUMENT-011 (ADR-024) later added matched-text highlighting and current-match emphasis without changing those counts or navigation. DOCUMENT-012 (ADR-025) later made each highlighted occurrence its own count and previous/next stop while keeping the same matching predicate and paragraph scroll anchors.
- Metadata, document title, section headings, and empty paragraphs are not searched. Matching is plain lowercase substring comparison.
- Search lives in a presentation-only fixed panel above the existing non-virtualized `SingleChildScrollView`; all visible paragraphs remain built. A future virtualized reader would need controller-based anchors.
- An already-open read-only search panel remains mounted if a rename/delete starts; the app-bar search action itself is hidden while a mutation is pending. Clearing search leaves the panel open and scroll position unchanged; closing it resets search state.

## Validation notes

- `dart format --output=none --set-exit-if-changed lib test`: passed, 69 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r compact`: passed, 240 tests (237 prior + 3 search page widget tests: case-insensitive match count/wrap-around/clear, empty-query/no-match states, and hiding search on a document with no paragraph text; existing pending/stale tests were extended for search action visibility).
- `flutter build apk --debug --target-platform android-arm64`: passed in 21.9s, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,459,524 bytes).
- No Android device/emulator was attached, so installation and on-device runtime behavior were not validated; remote CI was not verified from this environment.
- Before this task began, `DOCUMENT-009` was committed as `9bb7a6e` and pushed to `origin/main` (`e52a4ee..9bb7a6e`). After handoff, the user authorized "continue, commit and push": `DOCUMENT-010` was committed as `dd67a5b` (`feat: add in-document paragraph search (DOCUMENT-010)`) and pushed to `origin/main` (`9bb7a6e..dd67a5b`). Remote CI through `dd67a5b` was not verified.
- DOCUMENT-011 (ADR-024) later added presentation-only matched-text highlighting and current-match emphasis; DOCUMENT-012 (ADR-025) later extended counts and previous/next navigation to each highlighted occurrence, still with no editing or persistence changes.
