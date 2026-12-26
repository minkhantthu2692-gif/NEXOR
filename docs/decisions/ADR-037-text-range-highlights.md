# ADR-037: Saved text-range highlights in the viewer

- Status: Accepted
- Date: 2026-12-26
- Related task: DOCUMENT-023

## Context

DOCUMENT-022 (ADR-036) added whole-paragraph highlights stored apart from the canonical document JSON. Readers also want to mark part of a paragraph, not only the whole paragraph. A general text-selection gesture in the read-only viewer would need new selection UI, drag handling, and extra actions. The viewer already has in-document paragraph search (ADR-023, ADR-024, ADR-025) that finds the exact text ranges of every match in visible paragraphs. Letting the reader save the current search match as a highlight gives text-range highlights without a new selection UI.

Saved ranges must live next to existing whole-paragraph highlights, keep loading existing highlight files, and stay visually distinct from search matches and whole-paragraph marks.

## Decision

- Extend `DocumentHighlight` with optional `start` (inclusive) and `end` (exclusive) UTF-16 code unit offsets inside the paragraph's visible text. Both null means a whole-paragraph highlight; both set and `0 <= start < end` means a text-range highlight. One set without the other, negative starts, and empty/inverted ranges throw `InvalidDocumentException`. Equality, hash, and `toString` include the range. Nothing in the canonical document model or document JSON changes.
- Bump the highlights payload to `schemaVersion: 2` on the same `document_highlights/highlights-<hex id>.json` file and with the same strict codec rules. Version 2 items are `{"paragraphId": "..."}` for whole-paragraph highlights or `{"paragraphId": "...", "start": 0, "end": 4}` for ranges; both `start` and `end` must be present integers for a range. Duplicate highlights (same paragraph and range) are rejected; a paragraph may hold one whole-paragraph highlight plus any number of distinct ranges. `decode` still accepts `schemaVersion: 1` payloads (whole-paragraph highlights with `paragraphId` only, duplicate paragraphs rejected). `UnsupportedDocumentSchemaException.supportedVersion` is `2`. The repository path, ID limit, hex naming, error wrapping, and delete behavior are unchanged.
- `DocumentHighlightEditor` keeps `toggle(highlights, {paragraphId})` and `contains(highlights, paragraphId)` for whole-paragraph highlights only. It adds `toggleRange(highlights, {paragraphId, start, end})` (adds a missing range at the end, or removes an exact matching range while keeping all other highlights in order) and `containsRange(highlights, {paragraphId, start, end})`. Blank IDs and invalid ranges throw `InvalidDocumentException`. Results stay unmodifiable.
- Search occurrences now keep their `start` and `end` offsets. When a highlight repository is configured and search has a current match, the search panel shows an extra `IconButton` keyed `DocumentViewerPage.highlightMatchButtonKey` (`document-viewer-highlight-match-button`) with `Icons.highlight_outlined` / selected `Icons.highlight`, tooltip `Highlight match` / `Remove match highlight`, and `isSelected` semantics; it is disabled while no current match exists or a highlight write is in flight. Tapping it calls `DocumentHighlightEditor.toggleRange` for the current match range and writes the full updated list through `DocumentHighlightRepository.write`. Success shows `Match highlighted` or `Match highlight removed`; failures show the same typed, non-secret highlight SnackBar guidance and keep previous highlights. The search panel's existing match behavior, count, and navigation are unchanged.
- Paragraph rendering: search matches and saved range highlights are laid out as non-overlapping segments using their boundaries. Styling priority is: current search match (`primaryContainer`/`onPrimaryContainer`, `FontWeight.w600`), other search matches (`secondaryContainer`/`onSecondaryContainer`), saved range highlight (`primaryContainer`/`onPrimaryContainer`, regular weight), plain text. When a paragraph has neither search matches nor saved ranges, rendering is unchanged (plain `Text`). Whole-paragraph highlight styling (padded rounded `tertiaryContainer` container) wraps the paragraph body as before; saved ranges keep `primaryContainer` inside it. Ranges that are out of bounds or empty for the current paragraph text are ignored at render time.
- Non-goals: free text-selection or drag gestures, creating ranges outside the search match action, highlight colors/styles, overlapping-range conflict handling, notes/overview/search-panel redesign, canonical document model/JSON schema changes, migrations, new dependencies, logging, network access, or platform/Kotlin changes.

## Rationale

Reusing the search match range is the smallest way to create precise text-range highlights: it needs one button, no selection gestures, and uses offsets the viewer already computes. Keeping ranges in the same versioned highlight file avoids another store and lets one paragraph carry a whole-paragraph mark plus specific ranges. A version 1 read path keeps existing highlight files loading. Distinct priority rules keep search navigation clear while saved ranges stay visible and consistent with the existing Material 3 color roles.

## Consequences

- Users can highlight the current search match, see it saved as a range highlight, remove it by toggling it again, and keep it after closing search or reopening the document.
- Highlight files written after this change use `schemaVersion: 2`; older app builds that only read version 1 report an unsupported highlights schema. Version 1 files still load and become version 2 on their next highlight write.
- Ranges belong to one paragraph's visible text; if text changes in a future editor task, out-of-bounds ranges are ignored, not shown.
- Whole-paragraph highlights and range highlights can overlap visually; search styling wins over saved range styling.
- No new dependencies, network access, permissions, logging, or Kotlin/platform code are added; canonical document and notes files stay unchanged.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed (91 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- Highlight unit test files: passed (34 tests: 11 new/updated tests across domain, editor, codec, and repository suites).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed (66 tests: 62 prior + 4 new range-highlight widget tests).
- `flutter test -r compact`: passed (353 tests: 338 prior + 15 new/updated tests).
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 16.3s, total 20.6s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,740,205 bytes).
- No Android device/emulator was attached, so on-device rendering and touch behavior of the match-highlight action and range styling were not executed.
