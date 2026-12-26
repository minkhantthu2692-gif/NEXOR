# Handoff — DOCUMENT-020

- Status: implementation, tests, ADR-034, documentation, state updates, and handoff completed; feature commit `9b7f651` pushed to `origin/main` with explicit user authorization, together with the state/handoff follow-up commit.
- Agent/tool: Buffy (Freebuff)
- Date: 2026-12-26

## Summary

- The user authorized task `DOCUMENT-020` (notes overview that lists all paragraph notes in a document and jumps to the paragraph), with commit and push.
- Added a presentation-only Material 3 notes overview to `DocumentViewerPage`:
  - `notesButtonKey = Key('document-viewer-notes-button')`, `notesSheetKey = Key('document-viewer-notes-sheet')`, and `notesSheetItemKey(paragraphId)` (`document-viewer-notes-item-<paragraphId>`);
  - an app-bar action (`Icons.sticky_note_2_outlined`, tooltip `Notes overview`) shown only when the viewer is ready, a notes repository is configured, and at least one saved note matches a visible paragraph of the document; it is disabled while a note write is in flight and hidden during loading/error, without matching notes, and while rename/delete is pending; it stays available in stale-library states;
  - tapping the action opens a Material 3 `showModalBottomSheet<String>` with a `Notes` header, a `1 note`/`N notes` count, and a shrink-wrapped `ListView` of keyed `ListTile` rows in document paragraph order. Rows show the note text (3-line title), the paragraph text as an excerpt (2-line subtitle), and a leading `sticky_note_2_outlined` icon;
  - selecting a row pops the sheet with the paragraph ID and scrolls that paragraph into view through the existing `_paragraphKeys` anchors with `Scrollable.ensureVisible` (`NexorMotion.medium`/`standard`, top alignment) and refreshes scroll state; barrier/back dismissal leaves the scroll position unchanged;
  - the sheet shows the notes snapshot from when it opened; editing or deleting a note updates the overview on the next open, and removing the last matching note hides the app-bar action.
- No repository writes, persistence, model, codec, app-root, or dependency changes.

## Files changed

Feature commit `9b7f651`:

- `lib/features/documents/presentation/document_viewer_page.dart`
- `test/features/documents/presentation/document_library_page_test.dart` (2 new notes overview widget tests, 1 helper, 2 extra assertions in the existing "hides note actions" test)
- `docs/decisions/ADR-034-notes-overview.md` (new)
- `docs/ARCHITECTURE.md`
- `docs/ROADMAP.md`
- `docs/SECURITY.md`
- `docs/TECH_STACK.md`
- `README.md`

State/handoff documentation commit (follow-up):

- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/handoffs/DOCUMENT-020.md` (new; this file)
- `quick-start-prompt.md`

## Decisions

- Adopted `ADR-034`: reuse the contents-sheet pattern (modal bottom sheet + `Scrollable.ensureVisible` via paragraph anchors) for the notes overview, and show the app-bar action only when saved notes match visible paragraphs.
- The overview is read-only; removing notes stays in the per-paragraph note dialog. The sheet does not live-update while open.

## Tests added

- `lists notes in document order and jumps to the selected paragraph` — preloads notes for two paragraphs in reverse order, checks the app-bar action and tooltip, the sheet `Notes` header and `2 notes` count, document-order rows (alpha note above beta note), paragraph excerpts and row keys, and that selecting a later paragraph closes the sheet, scrolls it into view (near the top), and causes no document or note writes.
- `shows the notes overview only while notes exist` — action hidden before any note exists, shown after saving a note, sheet shows `1 note` and the note row, barrier tap closes the sheet, and the action is hidden again after deleting the last note.
- Extended `hides note actions when no note repository is configured` to also assert the notes overview action and tooltip are absent.

## Validation actually run

- `dart format --output=none --set-exit-if-changed .`: passed (82 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- `flutter test -r compact`: passed, 300 tests (298 prior + 2 new).
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 54 tests.
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 17.5s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,713,206 bytes, timestamp 12/26/2026 9:40 AM).
- No Android device/emulator was attached, so on-device rendering and touch behavior of the notes overview were not validated.

## Known limitations / blockers

- The overview lists notes in a snapshot taken at open time and does not live-update while open.
- Notes saved for paragraphs that are not visible in the loaded document are not listed.
- The overview is read-only; it has no edit/delete actions, search, or section grouping.
- No on-device runtime validation yet.
- Remote CI run status through `9b7f651` has not been verified.

## Documentation and state updated

- `docs/decisions/ADR-034-notes-overview.md` (new), `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `docs/TECH_STACK.md`, `README.md`.
- All `agent-system/state/*` files and `quick-start-prompt.md`.

## Remaining work within this task

- None for `DOCUMENT-020`. Feature commit `9b7f651` and the state/handoff follow-up commit were pushed to `origin/main` with explicit user authorization.

## Suggested next task (not authorized)

- `DOCUMENT-021` (text-range highlights or multiple notes per paragraph), `EDITOR-001` (content editor prototype), or `STORAGE-004` (database adapter/SAF import/export). Await explicit user authorization.

**Required final state: STOPPED — waiting for user instruction.**
