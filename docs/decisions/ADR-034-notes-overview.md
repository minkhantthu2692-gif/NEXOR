# ADR-034: Notes overview in the viewer

- Status: Accepted
- Date: 2026-12-26
- Related task: DOCUMENT-020

## Context

DOCUMENT-019 (ADR-033) added one note per paragraph, shown under its paragraph while reading and stored in a separate local notes store. Readers with many notes had no single place to see them or to move between annotated paragraphs. The viewer already has a contents bottom sheet (ADR-022) and per-paragraph `GlobalKey` anchors with `Scrollable.ensureVisible` jumps (ADR-019, ADR-023).

## Decision

- Add a presentation-only Material 3 notes overview to the ready viewer, shown only when a notes repository is configured and at least one saved note matches a visible paragraph of the loaded document. It is hidden while loading/error, for documents without matching notes, and while rename/delete is pending (which already replaces app-bar actions with a progress indicator); it stays available in stale-library states because it only reads already-loaded notes.
- App-bar action: `DocumentViewerPage.notesButtonKey = Key('document-viewer-notes-button')`, `Icons.sticky_note_2_outlined`, tooltip `Notes overview`. It is disabled while a note write is in flight.
- Tapping the action opens a Material 3 `showModalBottomSheet<String>` (`DocumentViewerPage.notesSheetKey = Key('document-viewer-notes-sheet')`) with a `Notes` header and a note count (`1 note`/`N notes`), and a shrink-wrapped `ListView` of keyed `ListTile` rows (`DocumentViewerPage.notesSheetItemKey(paragraphId)`) in document paragraph order. Each row shows the note text (up to 3 lines, `title`), the paragraph text as an excerpt (up to 2 lines, `subtitle`), and a `sticky_note_2_outlined` leading icon.
- Choosing a row pops the sheet with the paragraph ID and scrolls that paragraph into view through the existing `_paragraphKeys` anchor with `Scrollable.ensureVisible` (`NexorMotion.medium`/`standard`, top alignment), then refreshes the existing scroll state. Barrier or back dismissal leaves the scroll position unchanged.
- The sheet lists a snapshot of notes taken when it opens; it does not live-update while open. Deleting or editing a note from the note dialog updates the list on the next open, and removing the last matching note hides the app-bar action.
- Non-goals: editing or deleting notes from the overview sheet, highlighting notes or their paragraphs in the reading column, note search or filtering, grouping by section, persistence changes, new note fields, text-range highlights, multiple notes per paragraph, canonical document model/JSON schema changes, new dependencies, or platform/Kotlin changes.

## Rationale

A bottom-sheet list matches the existing contents navigation pattern and reuses the existing paragraph anchors and scroll motion. Showing the overview only when matching notes exist keeps the already crowded app bar free of dead actions and matches how search and contents actions appear only when there is content to use.

## Consequences

- No repository writes, persistence, logging, network access, permissions, new dependencies, or platform/Kotlin changes are added.
- The notes overview is read-only; removing notes still happens only from a paragraph's note dialog.
- Notes saved for paragraphs that are not visible in the loaded document do not appear in the overview.
- Note text and paragraph excerpts are shown only inside the app's existing viewer UI, under the same zoom and theme rules as other content.

## Validation notes

- `dart format --output=none --set-exit-if-changed .`: passed (82 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test -r compact`: passed (300 tests: 298 prior + 2 new notes overview widget tests).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed (54 tests).
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 17.5s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,713,206 bytes, timestamp 12/26/2026 9:40 AM).
- No Android device/emulator was attached, so on-device rendering and touch behavior of the notes overview were not validated.
