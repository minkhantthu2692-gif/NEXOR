# ADR-029: Untitled-section entries in the viewer contents sheet

- Status: Accepted (extended by ADR-030 for DOCUMENT-017 bottom page navigation, which leaves contents entries and current-section behavior unchanged)
- Date: 2026-12-25
- Related task: DOCUMENT-016

## Context

DOCUMENT-009 (ADR-022) added a read-only Material 3 contents bottom sheet that lists visible sections in document order and jumps the paragraph viewer to a selected section. That implementation intentionally listed only titled sections and created section anchors only for titled visible sections. DOCUMENT-013 (ADR-026) and DOCUMENT-014 (ADR-027) then used the titled visible sections to indicate the current section in the sheet and app bar.

Documents can contain visible sections without titles. Those sections render their paragraph content in the viewer but were absent from the contents sheet, could not be reached through contents navigation, and left the contents action hidden when every visible section was untitled. DOCUMENT-016 extends the existing contents sheet and section anchors to include untitled visible sections without changing the document model, persistence, or current-section rules.

## Decision

- List every visible section in the contents sheet in document order, not only titled visible sections:
  - derive entries from the viewer's existing `_visibleSections` result (sections with a title or at least one paragraph having non-empty runs);
  - keep section titles as the row labels when present;
  - for sections with a null title, generate a presentation-only label `Untitled section N`, where `N` is the 1-based count of untitled visible sections in document order (titled sections do not affect the numbering);
  - keep the existing `ListTile` key, `Icons.notes_outlined` leading icon, 3-line ellipsis, tap-to-pop-with-section-ID behavior, and Material 3 selected styling/semantics.
- Create the per-section `GlobalKey` anchors for all visible sections on a successful load, clear/replace them on reload, Retry, and controller/document-ID replacement, and let the existing `Scrollable.ensureVisible` jump path work for untitled rows too.
- Show the contents app-bar action whenever the ready viewer has at least one visible section, including all-untitled documents and retained-card stale-library states. Keep it hidden during viewer loading/error and rename/delete busy states.
- Keep current-section tracking, selected-row highlighting, and the app-bar current-section title based on titled visible sections only:
  - `_computeCurrentSectionId` and `_currentSectionTitle` continue to use `_titledSections`;
  - untitled rows are never marked current;
  - in mixed documents the selected/current titled section is still the titled visible section nearest the reading viewport, and untitled rows can be jumped to without becoming current;
  - all-untitled documents show the "Document" app-bar fallback and no selected contents row.
- Preserve reading progress, paragraph search with occurrence-level counts/navigation and highlighting, title rename, confirmed deletion, loading/error/Retry, empty-content guidance, read-only rendering, stale-library availability, pending-mutation behavior, and back navigation.
- Keep the change presentation-only: generated labels are not stored in the domain model or repository, and no repository writes, persistence, logging, network access, new dependencies, or platform/Kotlin changes are introduced.
- Non-goals: user-editable or persisted names for untitled sections, in-sheet search/filter or paragraph previews, untitled-section current-section app-bar titles, in-sheet live refresh, page navigation (later added as bottom page navigation by DOCUMENT-017; ADR-030), zoom/layout controls, annotations, content editing/replace, import/export/share, AI, cloud sync, router/deep links, new dependencies, or domain/model/codec/repository/controller/platform/Kotlin changes.

## Rationale

The viewer already renders and keys visible sections in one non-virtualized `SingleChildScrollView`. Reusing `_visibleSections` for the sheet and widening section anchors to all visible sections makes every rendered section discoverable through the existing contents action with minimal code and no data-model change. Numbering untitled rows independently gives stable human-readable labels without requiring titles in storage. Keeping current-section tracking restricted to titled sections preserves the existing app-bar semantics ("Current section: <title>") and avoids inventing a persistent location name for untitled sections; a nearby titled section remains the reading-location anchor in mixed documents.

## Consequences

- All-untitled documents now expose the contents action and list `Untitled section 1`, `Untitled section 2`, and so on; their app-bar title remains "Document".
- Mixed documents list titled and untitled sections in document order, keeping their original titles and numbering only the untitled rows. A titled section that happens to be named `Untitled section 1` can produce a duplicate visible label; labels are not persisted and are not guaranteed unique.
- Untitled rows participate in section keys, contents jumps, and scroll positioning, but never receive current-section selected styling or the app-bar current-section title. In mixed documents the nearest titled section may be above or below the jumped-to untitled section.
- Empty untitled sections with no non-empty paragraph content remain filtered out by `_visibleSections` and therefore still do not appear in the sheet or get anchors; empty-content documents continue to hide the contents action.
- Section keys now exist for untitled visible sections as well, so each scroll notification continues to iterate only titled sections for current-section measurement while the non-virtualized reader keeps all visible section render objects alive.
- No new dependencies, storage, controller APIs, or platform code were added.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed, 69 files, 0 changed.
- `flutter analyze`: passed, "No issues found!".
- `flutter test -r compact`: passed, 248 tests (246 prior + 2 new page widget tests; the existing contents and untitled-document tests were updated for untitled-section entries).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 38 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 9.4s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,471,122 bytes, timestamp 12/25/2026 6:51:06 PM).
- No Android device/emulator was attached (`adb devices -l` was empty), so installation and on-device runtime behavior were not validated.
- `DOCUMENT-016` was committed as `ad421f0` and pushed to `origin/main` with explicit user authorization (`git -c http.version=HTTP/1.1 ls-remote origin refs/heads/main` returned `ad421f0`; remote CI through `ad421f0` was not verified). The documentation follow-up (this ADR, `agent-system/handoffs/DOCUMENT-016.md`, docs/state updates, and the refreshed `quick-start-prompt.md`) was committed as `ca815b4` and pushed to `origin/main` with explicit user authorization (`ls-remote` confirmed `ca815b4`; remote CI through `ca815b4` was not verified).
