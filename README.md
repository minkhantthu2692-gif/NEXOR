# NEXOR

NEXOR is an offline-first Android document workspace built with Flutter and native Android/Kotlin integration where required. The Dart package name remains `universal_document_studio` for source/import stability; the user-facing app name is **NEXOR**.

**Current status:** Foundation scaffold with persisted settings, a Material 3 local document library on the Home destination with minimal local creation, and a document viewer opened from the library with local title rename, deletion, a contents sheet covering all visible sections (with fallback labels for untitled ones) and current-section indication, an app-bar indicator showing the current section while reading, a slim reading-progress bar under the app bar, bottom page navigation for documents with multiple linked pages, zoom/layout controls (zoom in/out, fit width, fit height), multiple per-paragraph notes saved locally apart from document content (each with its own edit action) with a notes overview sheet that jumps to the paragraph, whole-paragraph highlights saved locally and toggled per paragraph, saved text-range highlights created from the current search match and from free text selections in the viewer, and in-document paragraph search with occurrence-level match counts/navigation and highlighting. App-level routing now supports persistent per-destination stacks and `nexor://` deep links to destinations, the library, and local documents. A minimal content editor opened from the viewer edits paragraph text and start/center/end alignment and saves them in the canonical document JSON (schema version 2; version 1 files still load). This is not yet a full document editor or extraction application.

## Product principles

- Local-only data storage in the initial release.
- AI is optional and BYOK; core features must work without AI or network access.
- Google Material 3 / Material Expressive design language only.
- Custom structured Rich Text Editor with full control over document data and interactions.
- Feature-first, modular architecture with explicit contracts.
- Agent-agnostic project memory: repository documentation is the source of truth, never an agent's chat history or installation.
- Strict one-task-at-a-time implementation. After one authorized task is completed, validated, documented, and handed off, the agent MUST STOP and wait.

## Quick start

1. Install a compatible Flutter stable SDK (validated with Flutter 3.47.8 / Dart 3.13.7) and Android toolchain.
2. Open this folder in your preferred editor or coding agent.
3. Read `AGENTS.md`, then `agent-system/BOOTSTRAP.md`.
4. Run `flutter pub get` from the project root.
5. Run `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, and `flutter test`.
6. Review `docs/ROADMAP.md` before authorizing implementation tasks.

## GitHub repository

Remote `origin` is configured to:

`https://github.com/minkhantthu2692-gif/NEXOR.git`

Default branch: `main`. Never push secrets, API keys, personal documents, local databases, generated exports, or private test fixtures. See `docs/GIT_WORKFLOW.md`.

CI: `.github/workflows/ci.yml` runs on pushes and pull requests to `main` (format check, `flutter analyze`, `flutter test`) with Flutter 3.47.8. Remote CI run status for recent pushes (through `82940cf`) has not been verified from this environment.

## Project maturity

The foundation includes a small Flutter composition root, the application root and adaptive Material 3 navigation shell (`lib/app/` — bottom `NavigationBar` on compact widths, `NavigationRail` on wider layouts, `go_router ^14.8.1` routing with `StatefulShellRoute.indexedStack` per-destination stacks, canonical `/home`, `/projects`, `/scanner`, `/settings`, and `/home/documents/:documentId` routes, and `nexor://` Android deep links to destinations, the library, and local documents; unknown links show a Material 3 recovery page), centralized Material 3 design tokens/theme (`lib/design_system/`), pure-Dart storage/file-access contracts with in-memory test doubles (`lib/core/`), a typed settings model and schema-versioned `KeyValueStore` settings repository, a pure-Dart settings controller, and a Material 3 Settings screen wired into the app root with persisted theme mode (`lib/features/settings/`), a pure-Dart versioned canonical document model v1 core with a strict schema-versioned JSON codec, a file-backed local `DocumentRepository`, a pure-Dart document library controller, and a Material 3 document library on the Home destination wired at startup through `FileSystemFileStore` → `FileStoreDocumentRepository` → `DocumentLibraryController` → `DocumentLibraryPage` (`lib/features/documents/`; loading/error/empty/list/stale-refresh states, Retry, "Refresh documents", a title-prompt "New document" flow that persists an empty created document locally, and tappable cards opening a `DocumentViewerPage` with loading/error/Retry/back states, metadata, paragraph text, or empty-content guidance, plus app-bar title-rename and confirmed delete actions saved through the library controller, a Material 3 contents sheet that lists all visible sections in document order (titled sections by name and untitled ones with presentation-only `Untitled section N` fallback labels), jumps to a selected section, and marks the current titled section with Material 3 selected styling and semantics, an app-bar reading indicator showing the current section title (falling back to "Document" when there are no titled sections or the viewer is loading/error), a slim accessible determinate reading-progress bar under the app bar while the viewer is ready (derived from the existing scroll position and treating non-scrollable documents as complete), and a read-only search panel that counts and navigates each highlighted occurrence, emphasizes the current occurrence, and preserves original casing, plus bottom page navigation for documents with at least two page targets linked to visible paragraphs (previous/next controls, a current-page label or `Page X of N` fallback, and scroll-to-first-paragraph page anchors), plus an app-bar zoom/layout menu (zoom in/out clamped to 50%–200%, fit width, fit height) that scales reflowing content; no editor/import/export UI yet), a persistent `shared_preferences`-backed `KeyValueStore` adapter and an app-private `path_provider`/`dart:io` file-system `FileStore` adapter (`lib/platform/storage/`), Android platform scaffolding (`android/`), the Clean Architecture layer skeleton under `lib/`, architecture and product specifications, agent operating rules, task templates, decision records, and extension guidance. Dynamic color, editor/import/export workflows, a full reader beyond paragraph display with contents/page navigation, current-section/progress indication, and paragraph search with occurrence-level counts/navigation and match highlighting, multiple per-paragraph reader notes saved in a separate local notes store with a notes overview sheet, whole-paragraph and text-range highlights (including free text-selection ranges) saved in a separate local highlight store, a minimal paragraph text and alignment editor saved in the canonical document JSON (schema version 2; version 1 still readable), and a document database, SAF import/export, and backup/restore are intentionally not falsely marked as implemented. A debug APK builds locally; installation and runtime behavior on an Android device have not been verified. Implement features only through explicit, individually authorized tasks.
