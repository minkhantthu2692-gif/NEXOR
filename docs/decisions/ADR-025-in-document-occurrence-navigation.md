# ADR-025: Minimal occurrence-level search counting and navigation

- Status: Accepted
- Date: 2026-12-25
- Related task: DOCUMENT-012

## Context

DOCUMENT-011 (ADR-024) adds presentation-only matched-text highlighting to the DOCUMENT-010 paragraph search (ADR-023). Every non-overlapping literal occurrence in a matching paragraph is highlighted, but the status count and previous/next stops remain one per matching paragraph. A paragraph containing three highlighted occurrences therefore counts as one match and is only one stop, which makes the visible highlights disagree with the status and prevents readers from moving directly to each occurrence.

The viewer already owns the trimmed search query, all visible paragraph anchors, and the occurrence ranges used for highlighting. Occurrence navigation only needs to make those existing presentation ranges the unit of counting, current emphasis, and previous/next movement.

## Decision

- Keep the DOCUMENT-010/DOCUMENT-011 search model:
  - trim the query; empty/whitespace-only queries are inactive;
  - find non-overlapping literal, case-insensitive substring occurrences over each visible paragraph's joined `TextRun.text` in document order;
  - preserve original text and casing, search only visible non-empty paragraph text, and never search metadata, document titles, or section titles;
  - keep paragraph `GlobalKey` anchors, post-frame `Scrollable.ensureVisible` (`NexorMotion.fast`, `NexorMotion.standard`, top alignment), and loading/error/Retry, empty-content, read-only, stale-library, rename, deletion, contents, and pending-mutation behavior unchanged.
- Count and navigate each highlighted occurrence:
  - build an ordered `_SearchOccurrence` entry for every highlighted range, recording its paragraph ID and range index;
  - store these occurrences as the search results and make the status show the current occurrence and total occurrence count (`"<current> of <total> match"`/`"matches"`);
  - changing a non-empty query selects the first occurrence and scrolls to its paragraph; previous/next move by one occurrence and wrap around at both ends;
  - scroll targets remain paragraph anchors, so moving between occurrences in the same paragraph reuses the same anchor and may not change scroll position.
- Emphasize only the current occurrence:
  - pass the current `_SearchOccurrence` through `_ViewerContent` and `_SectionView` to `_ParagraphView`, which receives the current range index only for its own paragraph;
  - the current occurrence span uses `colorScheme.primaryContainer` background, `colorScheme.onPrimaryContainer` text, and `FontWeight.w600`;
  - every other highlighted occurrence, including other occurrences in the same paragraph, uses `colorScheme.secondaryContainer` background, `colorScheme.onSecondaryContainer` text, and regular weight.
- Reset occurrences, current index, and highlighting on clear, close, whitespace/no-match queries, loading, retry, and controller/document replacement. Search remains ephemeral presentation state with no repository writes, persistence, logging, or network activity.
- Non-goals: scrolling to the exact position of an individual occurrence within a paragraph, editing/replace, regex/fuzzy/diacritic search, metadata/title/section-title/cross-document search, annotations, share/import/export, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

## Rationale

Making each highlighted occurrence a count and navigation stop keeps the visible highlights, the live status, and previous/next behavior consistent without changing matching, parsing, or persistence. Keeping paragraph-level scroll anchors reuses the established `GlobalKey`/`ensureVisible` approach and avoids per-occurrence layout measurement or inline widget spans. Theme container/on-container roles plus bold weight keep the single current occurrence distinguishable in light and dark themes and beyond color alone.

## Consequences

- The status total and previous/next stops now equal the number of highlighted occurrences across all visible paragraphs.
- Current-occurrence emphasis moves within a paragraph before advancing to the next paragraph, and previous/next wrap across the full occurrence list.
- Every other occurrence stays highlighted with the non-current theme roles; clearing, closing, whitespace/no-match queries, loading, retry, and controller/document replacement remove all spans and reset navigation.
- Moving between occurrences in the same paragraph does not scroll to the exact inline range; paragraph anchors only bring the containing paragraph to the top of the viewport.
- The fixed search panel remains above the non-virtualized `SingleChildScrollView`, and an already-open read-only panel can remain mounted if rename/delete begins.

## Validation notes

- `dart format --output=none --set-exit-if-changed lib test`: passed, 69 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r compact`: passed, 242 tests (241 prior + 1 occurrence-count/navigation page widget test; highlighting test updated for occurrence-level emphasis).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 32 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed in 17.7s, producing `build/app/outputs/flutter-apk/app-debug.apk` (100,464,750 bytes).
- `adb devices -l`: no device/emulator attached; on-device runtime behavior was not validated.
- After the user's "commit, push and continue" instruction, DOCUMENT-011 was committed as `68810ab` and pushed to `origin/main` (`dd67a5b..68810ab`). Remote CI through `68810ab` was not verified.
- DOCUMENT-012 was committed as `e8c36fa` (`feat: add DOCUMENT-012 occurrence-level search counts and navigation (ADR-025)`) and pushed to `origin/main` after explicit user authorization; remote CI through `e8c36fa` was not verified.
