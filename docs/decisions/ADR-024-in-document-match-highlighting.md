# ADR-024: Minimal read-only match highlighting for in-document paragraph search

- Status: Accepted (extended by ADR-025 for DOCUMENT-012 occurrence-level counting/navigation)
- Date: 2026-12-25
- Related task: DOCUMENT-011

## Context

DOCUMENT-010 (ADR-023) adds presentation-only case-insensitive paragraph search to the read-only document viewer. Search shows a status count, scrolls to matching paragraphs, and moves between them, but the matched text is not visually distinguished and the current match has no emphasis. Readers need to see why a paragraph matched and which match is current without adding an editor, replace workflow, repository changes, or new dependencies. Occurrence-level navigation was also out of scope for this task and was later added by DOCUMENT-012 (ADR-025).

The viewer already renders all visible paragraphs as `Text` widgets inside a non-virtualized `SingleChildScrollView`. The search query, matching paragraph IDs, match index, and paragraph `GlobalKey`s are already owned by the document viewer state.

## Decision

- Keep DOCUMENT-010 search matching and navigation semantics unchanged:
  - query is trimmed; empty/whitespace queries are inactive;
  - paragraph membership and count still use plain lowercase substring `contains` over each visible paragraph's joined `TextRun.text`, with one match per matching paragraph in document order;
  - metadata, document title, section titles, and empty paragraphs are not searched;
  - previous/next still move by paragraph match and wrap around; clearing, closing, loading, error, retry, and controller/document replacement reset search state as before.
- Add presentation-only matched-text highlighting to `_ParagraphView`:
  - when an active query matches a paragraph, render it as a `Text.rich` `TextSpan` tree preserving the original paragraph text and casing;
  - split the paragraph into plain and matched spans and highlight every non-overlapping literal occurrence of the query in the paragraph, including multiple occurrences within the same paragraph;
  - highlighted occurrences in the current matching paragraph use `colorScheme.primaryContainer` as background, `colorScheme.onPrimaryContainer` as text color, and `FontWeight.w600` as an additional non-color current-match cue;
  - highlighted occurrences in other matching paragraphs use `colorScheme.secondaryContainer` as background, `colorScheme.onSecondaryContainer` as text color, and regular weight;
  - preserve the existing paragraph `Text` key and plain-text finder/accessibility text; when no ranges match (including empty query, no-match, or cleared/closed search), render a plain `Text` with the existing `bodyLarge`/1.5 line-height style and no rich spans.
- Build source highlight ranges with a lowercase lookup plus index mapping so original casing and text remain intact. At DOCUMENT-011 completion, the existing paragraph-level count and navigation behavior was kept even when a paragraph contained multiple highlighted occurrences; DOCUMENT-012 (ADR-025) later counts and navigates each highlighted occurrence individually.
- Preserve loading/error/Retry, empty-content guidance, stale-library search availability, read-only content, title rename, confirmed deletion, titled-section contents navigation, pending-mutation behavior, and the fixed search panel. Add no repository writes or persistence.
- Non-goals for DOCUMENT-011 (occurrence-level counts/navigation were later added by DOCUMENT-012; ADR-025): scrolling to individual occurrences within a paragraph, editing/replace, regex/fuzzy/diacritic search, metadata/title/section-title search, cross-document search, annotations, share/import/export, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

## Rationale

At DOCUMENT-011 completion, paragraph-level counts and scrolling kept the navigation model simple and aligned with the existing paragraph `GlobalKey` anchors; DOCUMENT-012 (ADR-025) later extended counts and navigation to each highlighted occurrence while retaining those paragraph anchors. Theme container/on-container roles preserve Material 3 contrast in light and dark themes, and the bold weight cue keeps the current match distinguishable beyond color alone. Rendering plain `Text` when no ranges exist avoids changing non-search document rendering and preserves existing finder/accessibility behavior.

## Consequences

- At DOCUMENT-011 completion, every matching occurrence inside a matching paragraph was visually highlighted, but the status count and previous/next stops remained one per matching paragraph. DOCUMENT-012 (ADR-025) later made each highlighted occurrence its own count/stop and emphasized only the current occurrence.
- At DOCUMENT-011 completion, current-match emphasis moved with previous/next wrap-around between matching paragraphs and used `primaryContainer`/`onPrimaryContainer` + `w600` for occurrences in the current paragraph; DOCUMENT-012 (ADR-025) later applied that emphasis only to the current occurrence and used `secondaryContainer`/`onSecondaryContainer` for all other occurrences.
- Clearing the query, entering a whitespace-only or no-match query, closing search, changing controller/document ID, or retrying/loading removes highlighting.
- Highlighting is ephemeral presentation state over the already-loaded document; queries, matches, and ranges are never persisted, logged, or sent anywhere, and content remains read-only.
- Search stays above the existing non-virtualized `SingleChildScrollView`; an already-open read-only search panel can remain mounted if rename/delete begins, with no layout changes to the scroll targets.

## Validation notes

- `dart format --output=none --set-exit-if-changed lib test`: passed, 69 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r compact`: passed, 241 tests (1 new paragraph-search highlighting page widget test; existing no-match/empty tests extended).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 31 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed in 18.0s, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,464,043 bytes).
- `adb devices -l`: no device/emulator attached; on-device behavior was not validated. Remote CI through `dd67a5b` was not verified.
- Before this task began, `DOCUMENT-010` was committed as `dd67a5b` and pushed to `origin/main` (`9bb7a6e..dd67a5b`). After this task, `DOCUMENT-011` was committed as `68810ab` and pushed to `origin/main` (`dd67a5b..68810ab`) with user authorization. Remote CI through `68810ab` was not verified.
- DOCUMENT-012 (ADR-025) later changed counts and previous/next navigation to each highlighted occurrence while retaining matching, highlighting, paragraph anchors, and all clear/no-match/empty states; it was committed as `e8c36fa` and pushed to `origin/main` with explicit user authorization.
