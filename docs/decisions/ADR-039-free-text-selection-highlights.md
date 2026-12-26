# ADR-039: Free text-selection highlights in the viewer

- Status: Accepted
- Date: 2026-12-26
- Related task: DOCUMENT-024

## Context

DOCUMENT-023 (ADR-037) added saved text-range highlights created from the current search match in the read-only viewer. Readers can also want to mark an arbitrary phrase they select directly in a paragraph. That needs a selection gesture and a toolbar action, without changing the canonical document model, highlight schema, or whole-paragraph and search-match flows.

The viewer already stores range highlights separately from documents, renders saved ranges with `primaryContainer` styling, and writes them through `DocumentHighlightRepository.write`. The smallest way to support free selection is to add Material text selection per paragraph and reuse the existing range-highlight editing and persistence paths.

## Decision

- Paragraph bodies in `DocumentViewerPage` are wrapped in a Material `SelectionArea` with a `SelectionListener` when the viewer has a highlight repository and is given a range-highlight callback. Paragraphs remain plain, non-selectable `Text` when no highlight repository is configured. Each paragraph has its own selection region, so a selection is limited to one paragraph.
- Before offering a highlight action, selected offsets are normalized: start/end are ordered and clamped to the paragraph text length, and leading/trailing whitespace is trimmed. Empty or whitespace-only selections expose no highlight action; this also keeps ranges aligned with visible text when a selection includes surrounding whitespace.
- The selection context menu starts from `SelectableRegionState.contextMenuButtonItems` and inserts a leading `ContextMenuButtonItem` when highlight actions are enabled and the normalized range is non-null: `Highlight selection` when that exact range is not saved for the paragraph, or `Remove selection highlight` when it is. Tapping the action hides the toolbar, clears the selection, and toggles the range through the existing viewer state.
- `_toggleRangeHighlight` guards repository/document readiness and pending edits like the existing highlight actions, uses `DocumentHighlightEditor.containsRange`/`toggleRange`, and writes the full list through `DocumentHighlightRepository.write` with the existing stale-completion handling, `Selection highlighted`/`Selection highlight removed` feedback, and typed non-secret error guidance. Canonical documents, highlight files, range codec, and rendering priorities are unchanged.
- Non-goals: selecting across paragraphs or blocks, custom selection handles or additional selection-menu actions, highlight colors/styles, overlap conflict resolution, changing the whole-paragraph toggle or search-match highlight action, notes/overview changes, canonical document model/JSON schema changes, editor-side highlight creation, migrations, new dependencies, logging, network access, or platform/Kotlin changes.

## Rationale

Flutter's Material `SelectionArea` and adaptive text-selection toolbar provide native selection gestures, handles, accessibility, and platform-appropriate menu layout without adding a custom selection engine or per-platform code. Limiting selection to one paragraph matches the existing range-highlight model, whose offsets address a single paragraph's visible text. Trimming and clamping selections avoids whitespace-only or out-of-bounds ranges while keeping saved offsets intuitive. Reusing `DocumentHighlightEditor` and the existing `_saveHighlights` path keeps validation, error handling, and pending-state behavior consistent with the paragraph and search-match highlight actions. Leaving paragraphs as plain `Text` without a highlight repository preserves the established read-only rendering and tests.

## Consequences

- Readers can long-press or drag to select text inside a paragraph and add or remove a saved range highlight from the selection toolbar; the highlight persists in the existing highlight file and uses the same `primaryContainer` range styling as search-created ranges.
- Selection cannot span paragraphs, whitespace-only selections show no highlight action, and selecting a range that only partially overlaps an existing saved range adds a separate range highlight (ranges may overlap visually; search styling still takes priority over saved ranges).
- Tapping the custom action clears the selection and hides the toolbar before saving; selection is ephemeral viewer state and is never logged or persisted beyond the existing highlight repository.
- Whole-paragraph highlights, search-match range highlighting, notes, search navigation, and document editing remain unchanged. No new dependencies, permissions, network access, or Kotlin/platform code are added.
- No Android device/emulator was attached, so the system selection gesture, handles, and toolbar on a physical device were not validated; widget tests exercise Android long-press and toolbar selection behavior.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed (95 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed (75 tests: 71 prior + 4 new selection-highlight widget tests).
- `flutter test -r compact`: passed (377 tests: 373 prior + 4 new tests).
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task 29.4s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,770,414 bytes).
- No Android device/emulator was attached, so on-device selection and toolbar behavior was not executed.
