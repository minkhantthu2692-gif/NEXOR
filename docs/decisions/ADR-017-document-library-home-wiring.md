# ADR-017: Document library on the Home destination and runtime wiring

- Status: Accepted
- Date: 2026-12-25
- Related task: DOCUMENT-004

## Context

DOCUMENT-001 through DOCUMENT-003 delivered a canonical document model/codec, `FileStoreDocumentRepository` over `FileSystemFileStore`, and a pure-Dart `DocumentLibraryController`, but the runtime app still rendered a placeholder Home page (`HomePage`), `NexorApp` had no document repository dependency, and `main.dart` composed only settings persistence. Users could not see locally stored documents, and the document persistence path was never exercised from the running app.

## Decision

- `NexorApp` now requires both `SettingsRepository` and `DocumentRepository`. It owns and disposes a `DocumentLibraryController` created from the injected repository, starts `load()` in `initState` (mirroring `SettingsController`), and passes the controller to `AppShell` and the Home destination.
- `lib/main.dart` remains the single production composition root. It composes `FileStoreDocumentRepository(FileSystemFileStore())` alongside `KeyValueSettingsRepository(SharedPreferencesKeyValueStore())` and passes both into `NexorApp`. No new dependency, service locator, or DI framework was added.
- Add `lib/features/documents/presentation/document_library_page.dart` (`DocumentLibraryPage`) as the Material 3 Home destination. It subscribes to `DocumentLibraryController`, handles controller replacement in `didUpdateWidget`, and renders:
  - loading: centered progress indicator and "Loading documents…";
  - error with no loaded documents: card with "Couldn't load documents", typed-error-specific guidance, and Retry (`controller.load()`);
  - empty: "No documents yet" card;
  - list: "Document library" header with document count and one `Card` per document showing a provenance icon/label, title, authors when present, and a localized "Updated" date (`MaterialLocalizations.formatShortDate`);
  - stale error: when a refresh fails but the controller retains the last loaded list (`status == error` with non-empty documents), the list stays visible under a Material `errorContainer` banner ("Couldn't refresh documents. Showing the last loaded library…") with Retry.
- `AppShell` accepts the `DocumentLibraryController`, renders `DocumentLibraryPage` on the Home destination, and replaces the non-functional Search action with a working "Refresh documents" action that calls `controller.refresh()`.
- Delete the obsolete placeholder `lib/app/shell/home_page.dart` (fake import/create/search/navigation controls and the indeterminate foundation progress indicator).
- Library failures never offer reset or delete recovery; typed failures surface as messages with retry/reload only, so stored documents are preserved.
- Non-goals: create/delete/open UI, reader, editor, import/export, AI, cloud sync, search/sort/pagination, optimistic mutations, new packages, and platform/Kotlin changes. The controller's `create`, `save`, `delete`, and `loadDocument` APIs remain unexercised by this UI.

## Rationale

Constructor injection through `NexorApp` mirrors SETTINGS-002, keeps `main.dart` the only production composition point, and lets widget tests inject an in-memory `FileStore`-backed repository. A feature-owned stateful presentation widget keeps controller subscription and disposal in the presentation layer while the pure-Dart application/domain/data layers stay Flutter-free. Reusing the controller's retained-list behavior via an explicit stale-data banner avoids silently hiding or discarding known documents. Removing the placeholder Home page eliminates dead controls and the old blocking indeterminate animation.

## Consequences

- `NexorApp` callers and tests must supply a `DocumentRepository` in addition to `SettingsRepository`.
- App startup lists `documents/` under the app support directory through `FileSystemFileStore` (on Android `Context.getFilesDir()`, app-private and unencrypted). A missing or empty directory renders the empty state.
- Any corrupt, malformed, or unsupported-schema document file fails the whole list load (existing repository semantics) and surfaces the error state; the UI offers only Retry and preserves the files.
- The full library list and documents are held in memory, consistent with ADR-015 and ADR-016; there is no index, pagination, or payload-size limit. With no mutation UI, the runtime library is read-only.
- `HomePage` and its placeholder content are removed. Widget tests that pump the full app no longer have to avoid `pumpAndSettle` because of an indeterminate Home progress indicator; tests still use bounded pumps while a load is pending.
- The AppBar refresh action stays enabled while loading; `DocumentLibraryController.refresh()` ignores requests during mutations and uses a generation token to discard stale results.
- Error-view Retry and stale-banner Retry call `load()`; the AppBar action calls `refresh()`. Both share the controller's reload semantics.
- `flutter build apk --debug --target-platform android-arm64` succeeds, but no Android device/emulator was attached in this environment, so installation and on-device runtime behavior were not executed.

## Validation notes

- `dart format --output=none --set-exit-if-changed .` passed (0 changed).
- `flutter analyze` passed: No issues found.
- `flutter test -r expanded` passed: 206 tests (194 prior + 8 page widget tests + 4 app wiring tests).
- `flutter build apk --debug --target-platform android-arm64` passed in 165.7s and produced `build/app/outputs/flutter-apk/app-debug.apk` (82,639,231 bytes).
- Not run: installation or runtime checks on a physical device/emulator, or remote CI verification.
