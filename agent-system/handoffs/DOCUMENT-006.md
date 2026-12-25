# Handoff — DOCUMENT-006

- Status: completed (uncommitted/unpushed; commit/push requires separate user authorization)
- Agent/tool: opencode
- Date: 2026-12-25

## Summary

- Added a minimal read-only Material 3 document viewer opened from tappable Home library cards, following `DOCUMENT-005`'s suggested next task and `ADR-019`.
- `DocumentViewerPage(controller, documentId)` is pushed as a full-screen `MaterialPageRoute` with its own `Scaffold`/`AppBar` ("Document") and standard back navigation. It calls `DocumentLibraryController.loadDocument(documentId)` on open and Retry, uses local loading/ready/error state with a token (discarding stale completions and stopping after dispose), and does not submit/subscribe to the controller or mutate the library.
- Ready view shows the title, provenance icon/label, localized updated date, authors when present, section titles, and paragraph text with runs joined in order; documents without visible sections show a "No content yet" card. Error states map missing, newer-schema, storage, operation, and fallback failures to non-destructive Retry guidance without exposing paths, IDs, or content. No edit/rename/delete/share/import controls or text fields exist.
- Library cards now use `ListTile.onTap` plus a trailing chevron to navigate; cards remain openable during a stale-refresh error because `loadDocument` does not require a ready library. Shared provenance label/icon helpers moved to `presentation/document_source_display.dart`.
- Tests added: 4 page viewer widget tests (load success/back, empty content, storage error/retry, newer-schema guidance) and 1 app integration test (real repository: Home library → viewer content → back); total suite is 220 tests.

## Files changed

- `lib/features/documents/presentation/document_viewer_page.dart` (new)
- `lib/features/documents/presentation/document_source_display.dart` (new shared provenance helpers)
- `lib/features/documents/presentation/document_library_page.dart` (tappable cards, chevron, shared helpers, doc comments)
- `test/features/documents/presentation/document_library_page_test.dart` (read-capable fake repository, viewer tests)
- `test/app/app_document_library_test.dart` (viewer navigation integration test)
- `docs/decisions/ADR-019-read-only-document-viewer.md` (new)
- `README.md`
- `docs/ARCHITECTURE.md`
- `docs/ROADMAP.md`
- `docs/TECH_STACK.md`
- `docs/SECURITY.md`
- `docs/DESIGN_SYSTEM.md`
- `agent-system/state/PROJECT_STATE.md`
- `agent-system/state/CURRENT_PHASE.md`
- `agent-system/state/CURRENT_TASK.md`
- `agent-system/state/ACTIVE_TASKS.md`
- `agent-system/state/BLOCKERS.md`
- `agent-system/state/NEXT_ACTIONS.md`
- `agent-system/handoffs/DOCUMENT-005.md` (post-push status correction to `4cb9f94`)
- `agent-system/handoffs/DOCUMENT-006.md` (new)
- Repository memory restored for `DOCUMENT-004` (pushed as `ac396b0`) and `DOCUMENT-005` (pushed as `4cb9f94`); `main` equals `origin/main`; `DOCUMENT-006` is uncommitted/unpushed.

## Decisions

- Adopted `ADR-019` (read-only viewer): push a dedicated full-screen page above the shell instead of adding a navigation destination; load by ID through `DocumentLibraryController.loadDocument`; local lifecycle-aware state; typed non-destructive errors with Retry; paragraph/run rendering; explicit empty-content state; no editing or destructive actions.
- Kept `DocumentLibraryController`, repository, codec, and domain model unchanged; the viewer only consumes existing read APIs.
- Shared provenance icon/label presentation mapping between library and viewer to avoid duplication.
- Displayed paragraphs with non-empty runs and skipped empty paragraphs; joined all `TextRun.text` values in order without styling or run-level layout.
- Added focused tests without adding dependencies or platform/Kotlin changes.

## Validation actually run

- `C:\flutter\bin\dart.bat format lib test` — passed (65 files, 0 changed).
- `C:\flutter\bin\flutter.bat analyze` — passed (no issues found).
- `C:\flutter\bin\flutter.bat test -r expanded` — passed (220 tests: 215 prior + 4 page viewer tests + 1 app integration test).
- `C:\flutter\bin\flutter.bat build apk --debug --target-platform android-arm64` — passed in 15.1s; `build/app/outputs/flutter-apk/app-debug.apk` is 100,435,895 bytes.
- `adb devices -l` (via `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`) — no device/emulator attached; installation/on-device run not performed.
- Git final check: HEAD `4cb9f94` (`main...origin/main`), with `DOCUMENT-006` changes present only in the working tree (uncommitted/unpushed).

## Known limitations / blockers

- Viewer is read-only and paragraph-only: no editor, rename/delete, import/export/share, table of contents, section/page navigation, search, zoom, annotations, AI, or cloud sync.
- The viewer loads once on open and on Retry; it does not auto-refresh if the document changes while open.
- Full-screen route hides the shell navigation; no router/deep link/keyboard or layout customization.
- Empty paragraphs are skipped; documents with no visible sections show empty-content guidance.
- Full document library is loaded into memory; no database/index, migrations, payload-size limits, or additional block types.
- No Android device/emulator was attached; on-device behavior is unvalidated. Android builds took 15.1s after prior successful builds; Gradle/Maven issues remain environment-related.
- Remote CI status through `4cb9f94` was not verified.
- `DOCUMENT-006` changes remain uncommitted and unpushed pending separate user authorization.

## Documentation and state updated

- Updated `README.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/TECH_STACK.md`, `docs/SECURITY.md`, and `docs/DESIGN_SYSTEM.md` for the viewer and current status.
- Added `docs/decisions/ADR-019-read-only-document-viewer.md`.
- Updated all `agent-system/state/*` files: recorded `DOCUMENT-004`/`DOCUMENT-005` pushes, `DOCUMENT-006` complete but uncommitted/unpushed, total test count 220, build result, viewer behavior/limitations, and suggested `DOCUMENT-007`.
- Corrected `agent-system/handoffs/DOCUMENT-005.md` to reflect its commit/push as `4cb9f94`.

## Remaining work within this task

- None; documentation and state are complete.

## Suggested next task (not authorized)

- `DOCUMENT-007` — Add a minimal local document rename flow: provide a Material 3 action (for example, in the viewer app bar) that opens a title prompt, validates/trims the new title, saves updated metadata through `DocumentLibraryController.save`, and refreshes the visible library on return; no delete, content editing, import/export, AI, or cloud sync.

**Required final state: STOPPED — waiting for user instruction.**
