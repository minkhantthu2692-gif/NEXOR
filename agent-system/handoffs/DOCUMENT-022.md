# Handoff — DOCUMENT-022

- Status: implementation, tests, ADR-036, documentation, state updates, and handoff completed; feature commit `a287fcc` pushed to `origin/main` with explicit user authorization, together with the state/handoff follow-up commit.
- Agent/tool: Buffy (Freebuff)
- Date: 2026-12-26

## Summary

- The user authorized task `DOCUMENT-022` with the chosen variant **whole-paragraph highlight**, with commit and push.
- Added a whole-paragraph highlight feature stored apart from the canonical document JSON:
  - `DocumentHighlight` (value object with a non-blank `paragraphId`), `DocumentHighlightRepository` (`read`/`write`/`delete`), `DocumentHighlightEditor` (`toggle`, `contains`), strict `DocumentHighlightJsonCodec` (`schemaVersion: 1`, payload `{schemaVersion, documentId, highlights: [{paragraphId}]}`), and `FileStoreDocumentHighlightRepository` (`document_highlights/highlights-<hex id>.json`, same hex naming, 120-byte ID limit, and error wrapping as notes; unsupported schema errors propagate).
  - `DocumentViewerPage` accepts optional `documentHighlightRepository`. Highlights load after the document is ready; a load failure shows a SnackBar and leaves the viewer readable.
  - Each visible paragraph shows a compact `IconButton` in a shared right-aligned action row with its `Add note` button: `highlightButtonKey(paragraphId)`, `Icons.highlight_outlined`/selected `Icons.highlight`, tooltip `Highlight paragraph`/`Remove highlight`. A highlighted paragraph body is wrapped in a padded, rounded `tertiaryContainer` `Container` (`highlightContainerKey(paragraphId)`) with `onTertiaryContainer` text; notes remain separate cards below.
  - Toggling writes the full highlight list through the repository, disables highlight buttons while writing, discards stale completions with a token, shows `Paragraph highlighted`/`Highlight removed`, and shows typed non-secret SnackBar guidance on failure while keeping previous highlights.
  - After a confirmed document deletion succeeds and the viewer pops, the viewer removes the document's highlight file next to the notes cleanup and shows a separate non-secret SnackBar on cleanup failure.
  - `NexorApp`, `createNexorRouter`, and `main.dart` now require/pass `DocumentHighlightRepository` (`FileStoreDocumentHighlightRepository(FileSystemFileStore())` in production). `DocumentLibraryPage` and `DocumentViewerPage` accept it as optional; without it highlight controls and styling are hidden.
- App wiring tests and other `NexorApp` test helpers were updated to pass the new required repository.

## Files changed

Feature commit `a287fcc`:

- `lib/features/documents/domain/document_highlight.dart` (new)
- `lib/features/documents/domain/document_highlight_repository.dart` (new)
- `lib/features/documents/application/document_highlight_editor.dart` (new)
- `lib/features/documents/data/document_highlight_json_codec.dart` (new)
- `lib/features/documents/data/file_store_document_highlight_repository.dart` (new)
- `lib/features/documents/presentation/document_library_page.dart`
- `lib/features/documents/presentation/document_viewer_page.dart`
- `lib/app/app.dart`
- `lib/app/routing/app_router.dart`
- `lib/main.dart`
- `test/features/documents/domain/document_highlight_test.dart` (new)
- `test/features/documents/application/document_highlight_editor_test.dart` (new)
- `test/features/documents/data/document_highlight_json_codec_test.dart` (new)
- `test/features/documents/data/file_store_document_highlight_repository_test.dart` (new)
- `test/features/documents/presentation/document_library_page_test.dart` (fake highlight repository, helper, `_pumpLibrary` parameter, 6 new widget tests)
- `test/widget_test.dart`, `test/features/settings/presentation/settings_page_test.dart`, `test/design_system/nexor_theme_test.dart`, `test/app/app_shell_test.dart`, `test/app/app_routing_test.dart`, `test/app/app_document_library_test.dart` (pass the new required highlight repository)
- `docs/decisions/ADR-036-whole-paragraph-highlights.md` (new)
- `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `docs/TECH_STACK.md`, `README.md`

State/handoff documentation commit (follow-up):

- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/handoffs/DOCUMENT-022.md` (new; this file)
- `quick-start-prompt.md`

## Decisions

- Adopted `ADR-036`: whole-paragraph highlights stored in a separate versioned per-document local file; toggle by paragraph ID; highlighted paragraph gets a `tertiaryContainer` mark and an `onTertiaryContainer` text color so it stays distinct from search highlights (`primaryContainer`/`secondaryContainer`); edit action is a per-paragraph toggle next to `Add note`.
- Text-range highlights were kept out of scope.

## Tests added

- Domain (2): value equality, blank paragraph rejection.
- Editor (5): toggle add/remove/order, add-then-remove, `contains`, immutability, blank rejection.
- Codec (8): round-trip payload shape, empty list, blank document ID, malformed JSON and unsupported/typed schema, unknown/missing fields, mismatched document and duplicates, invalid values.
- Repository (9): versioned JSON path under `document_highlights/`, empty read, replace/order, separate documents, idempotent delete, ID validation, malformed/mismatched files, unsupported schema, storage error wrapping.
- Widget (6): toggling highlight on/off without document changes (including `tertiaryContainer` color and both SnackBar messages), loading saved highlights and toggling one of two paragraphs, write failure message and unchanged state, load failure without failing the viewer, hidden actions without a repository, highlight cleanup after document deletion.

## Validation actually run

- `dart format .` then `dart format --output=none --set-exit-if-changed .`: passed (91 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- Highlight unit test files: passed.
- `flutter test test/features/documents/presentation/document_library_page_test.dart -r compact`: passed, 62 tests.
- `flutter test -r compact`: passed, 338 tests (309 prior + 29 new).
- `flutter build apk --debug --target-platform android-arm64`: passed (Gradle task reported 16.4s, total 20.6s), producing `build/app/outputs/flutter-apk/app-debug.apk` (100,730,897 bytes).
- No Android device/emulator was attached, so on-device rendering and touch behavior of the highlight controls were not validated.

## Known limitations / blockers

- Highlights are whole-paragraph only; text-range highlights are not implemented.
- Highlight colors and styles are not selectable; a paragraph is highlighted once.
- Highlights for paragraphs that no longer exist remain in the highlight file but are not shown.
- No on-device runtime validation yet.
- Remote CI run status through `a287fcc` has not been verified.

## Documentation and state updated

- `docs/decisions/ADR-036-whole-paragraph-highlights.md` (new), `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `docs/TECH_STACK.md`, `README.md`.
- All `agent-system/state/*` files and `quick-start-prompt.md`.

## Remaining work within this task

- None for `DOCUMENT-022`. Feature commit `a287fcc` and the state/handoff follow-up commit were pushed to `origin/main` with explicit user authorization.

## Suggested next task (not authorized)

- `DOCUMENT-023` (text-range highlights in the viewer), `EDITOR-001` (content editor prototype), or `STORAGE-004` (database adapter/SAF import/export). Await explicit user authorization.

**Required final state: STOPPED — waiting for user instruction.**
