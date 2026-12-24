# Handoff — STORAGE-003

- Status: completed (uncommitted)
- Agent/tool: OpenCode (deepseek-v4.1-flash-free)
- Date: 2026-12-24

## Summary

Completed dependency review for app-private file storage and implemented a persistent `FileSystemFileStore` over `dart:io` rooted at `path_provider`'s `getApplicationSupportDirectory()` (Android `Context.getFilesDir()`). Added typed `StorageIoException` and 12 adapter tests. No feature wiring or custom Kotlin was added.

Added:

- `path_provider: ^2.1.6` runtime dependency; `flutter pub get` resolved `path_provider 2.1.7`, `path_provider_android 2.3.2`, `path_provider_foundation 2.6.1`, and `jni_flutter 1.1.1` (4 new lock entries; 56 -> 60 packages).
- `lib/core/errors/storage_exceptions.dart` — added `StorageIoException(operation, {path, cause})` for underlying adapter I/O and root-resolution failures.
- `lib/platform/storage/file_system_file_store.dart` — `RootDirectoryResolver` typedef and `FileSystemFileStore implements FileStore`:
  - lazy root resolution, cached only after success; failure wrapped in `StorageIoException('resolve root')` and retried on the next operation; optional injectable resolver for tests defaulting to `getApplicationSupportDirectory`;
  - resolves validated `StoragePath` segments beneath the root with `Platform.pathSeparator`;
  - `exists`/`read`/`delete`/`list` use `followLinks: false`; only regular files count as entries; missing/non-file read/delete throws `StorageNotFoundException`; `list` returns sorted immediate regular-file names only and empty for missing/non-directory paths;
  - `read` streams chunks via `openRead`; `write` creates parents, streams via `IOSink.addStream` into a unique temp file under `<root>/.nexor-tmp/`, flushes/closes, then renames over the target; on stream or filesystem failure the temp file is deleted and previous content remains intact;
  - wraps `FileSystemException`s in `StorageIoException`; input stream errors (e.g., `StateError`) are rethrown unchanged after cleanup.
- `test/platform/storage/file_system_file_store_test.dart` — 12 tests using real `dart:io` and temp directories with injected root resolver: cross-instance persistence/overwrite, root + nested parent creation, empty/binary/chunked/unicode content, typed not-found behavior, strict delete, sorted immediate listing, failed-stream preservation + temp cleanup (existing and new target), directory collisions, I/O failure wrapping, root failure wrapping + retry, lazy root caching.
- `docs/decisions/ADR-013-file-store-adapter.md`.
- `agent-system/handoffs/STORAGE-003.md`.

## Files changed

- Added: `lib/platform/storage/file_system_file_store.dart`, `test/platform/storage/file_system_file_store_test.dart`, `docs/decisions/ADR-013-file-store-adapter.md`, `agent-system/handoffs/STORAGE-003.md`
- Modified: `lib/core/errors/storage_exceptions.dart`, `pubspec.yaml`, `pubspec.lock`, `docs/ARCHITECTURE.md`, `docs/TECH_STACK.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `README.md`, `agent-system/state/PROJECT_STATE.md`, `CURRENT_PHASE.md`, `CURRENT_TASK.md`, `ACTIVE_TASKS.md`, `BLOCKERS.md`, `NEXT_ACTIONS.md`

## Decisions

- ADR-013: admit `path_provider ^2.1.6` (Flutter Authors, BSD-3-Clause) instead of a custom Kotlin MethodChannel; use `getApplicationSupportDirectory()` (`Context.getFilesDir()`) rather than documents/temp/external directories.
- `FileSystemFileStore` is plain Dart over the plugin and `dart:io`; tests inject `RootDirectoryResolver` and never invoke the platform plugin, so they run on the host with real file I/O.
- Writes are staged inside `<root>/.nexor-tmp/` (same filesystem) and atomically renamed; the staging directory is internal and hidden from user-directory listings. Crash leftovers are not swept.
- `.nexor-tmp` is internal; backup/cleanup should exclude it from user data. Adapter remains unencrypted and app-private.
- Missing targets are strict for read/delete and non-strict for list/exists per contract; symlinks and directories are not treated as files.
- Added `StorageIoException` for OS/adapter failures; caller stream errors propagate unchanged after cleanup.
- No `NexorApp`/`main.dart` wiring because no feature uses `FileStore` yet. Android backup defaults may include `filesDir`; sensitive data policy remains future work.

## Validation actually run

| Command | Result |
|---|---|
| `flutter pub get` | Passed; added `path_provider 2.1.7`, `path_provider_android 2.3.2`, `path_provider_foundation 2.6.1`, `jni_flutter 1.1.1` |
| `dart format .` | Passed; final pass 0 changed |
| `dart format --output=none --set-exit-if-changed .` | Passed (40 files, 0 changed) |
| `flutter analyze` | Passed: No issues found |
| `flutter test test/platform/storage/file_system_file_store_test.dart -r expanded` | Passed: 12 tests |
| `flutter test -r expanded` | Passed: 84 tests (72 existing + 12 new) |
| `flutter build apk --debug` | Failed: first attempt ended after 820.5s with Gradle `:gradle:compileKotlin` unable to download `kotlin-compiler-embeddable-2.2.21.jar` from Maven Central (`Read timed out`); Flutter's automatic retry #1 also remained blocked on network downloads and was stopped after roughly 15 minutes. No APK was produced. |

Issues fixed during validation: `_resolvePath` helper signature and local-variable shadowing in the adapter; test async* functions returning `Stream<List<int>>`; missing trailing comma lint in a test assertion.

Build failure analysis: the failure happened while Gradle was building Flutter tooling's own `:gradle` plugin (before app dependencies were compiled), so it is an environment/network limitation and neither proves nor disproves `path_provider_android` compatibility. No APK exists in `build/app/outputs/flutter-apk/`.

Not run: Android device/emulator install or interactive file I/O verification.

## Known limitations / blockers

- `FileSystemFileStore` is not yet wired into `NexorApp`, `main.dart`, or any feature; no managed path conventions, backup/restore, cache eviction, storage accounting, or quota policy exist.
- `.nexor-tmp` crash leftovers are not automatically cleaned; no global cleanup of the staging directory.
- Writes need temporary space roughly equal to the new file while the old file exists; atomic replacement relies on rename within the root filesystem.
- No Storage Access Framework import/export; only app-private storage is supported. No encryption; secrets must not be stored here.
- Android runtime behavior of `path_provider_android 2.3.2` (JNI implementation) and on-device persistence remain unverified; the debug APK build failed on a Maven Central network read timeout in Flutter's Gradle plugin build, and no device/emulator was available.
- Resolved `path_provider*` versions require Flutter >= 3.47.0 / Dart ^3.13.0; `jni_flutter 1.1.1` is newly added transitively.
- STORAGE-003 changes remain uncommitted/unpushed.
- Existing environment issues remain: Git pushes need HTTP/1.1; GitHub API requests timed out earlier; no Android device/emulator connected.

## Documentation and state updated

- `docs/ARCHITECTURE.md`: implementation status, remaining gaps, storage exception list, new app-private file-system adapter section, platform-layer note.
- `docs/TECH_STACK.md`: runtime dependency list/resolved versions and file-storage baseline.
- `docs/ROADMAP.md`: Phase 2 status includes STORAGE-003.
- `docs/SECURITY.md`: app-private file adapter traversal/symlink/staging/encryption/backup notes.
- `README.md`: maturity paragraph includes the file-system `FileStore` adapter and remaining gaps.
- `docs/decisions/ADR-013-file-store-adapter.md`: accepted decision, dependency admission checklist, validation notes.
- All `agent-system/state/*` files updated; current task cleared.
- `agent-system/handoffs/STORAGE-003.md` (this file).

## Remaining work within this task

None in code scope. Commit/push and Android runtime verification await separate authorization.

## Suggested next task (not authorized)

`DOCUMENT-001` — Define the versioned canonical document model v1 core in pure Dart (document identity/metadata, provenance, pages/sections, paragraphs, and text runs with schema version), including JSON serialization/validation and unit tests; no editor UI, import/export engines, or persistence wiring. Do not begin it without a separate user instruction.

**Required final state: STOPPED — waiting for user instruction.**
