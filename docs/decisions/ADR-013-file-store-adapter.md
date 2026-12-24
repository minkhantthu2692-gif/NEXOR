# ADR-013: Admit `path_provider` and implement an app-private file-system `FileStore`

- Status: Accepted
- Date: 2026-12-24
- Related task: STORAGE-003

## Context

`FileStore` was defined by STORAGE-001, but the only implementation was the test-only `InMemoryFileStore`. Document workflows need app-managed binary files (original imports, working copies, derived artifacts) that persist across process restarts without exposing internal storage to the user or requesting broad storage permissions. Pure Dart cannot discover Android's app-private storage directory on its own. STORAGE-003 authorized dependency review and a persistent app-private `FileStore` adapter.

## Decision

- Admit `path_provider: ^2.1.6` (Flutter Authors, BSD-3-Clause). Pub resolves `path_provider 2.1.7`, `path_provider_android 2.3.2`, `path_provider_foundation 2.6.1`, and `jni_flutter 1.1.1`; `path_provider_platform_interface 2.1.3`, `path_provider_linux 2.2.3`, and `path_provider_windows 2.3.1` were already present transitively.
- Use `getApplicationSupportDirectory()` as the storage root. On Android, `path_provider_android 2.3.2` returns `Context.getFilesDir()`: app-private, non-user-visible, and persistent until app data is cleared or the app is uninstalled. Do not use temporary/cache directories (system-cleared) or external storage (user-accessible) for app-managed files.
- Implement `FileSystemFileStore implements FileStore` in `lib/platform/storage/file_system_file_store.dart` over `dart:io`:
  - optional `RootDirectoryResolver` constructor hook, defaulting to the `getApplicationSupportDirectory` tear-off; the root is resolved lazily, cached only after success, and resolution failures are retried on the next operation;
  - resolve validated `StoragePath` segments under the root with `Platform.pathSeparator` (no path package dependency);
  - `exists`, `read`, and `delete` inspect entries with `followLinks: false` and treat only regular files as present; missing or non-file targets produce `StorageNotFoundException` for read/delete;
  - `list` returns sorted immediate regular-file names only, excluding nested descendants, subdirectories, symlinks, and adapter staging internals; missing or non-directory paths return an empty list;
  - `write` creates missing parents, streams input into a unique temporary file under `<root>/.nexor-tmp/`, flushes and closes it, then renames it over the target. A failing input stream or filesystem error deletes the temporary file and leaves any previous target intact. The staging directory is internal and must not be used for user data; crash-leftover temporary files stay out of user directories.
- Add `StorageIoException(operation, {path, cause})` to `lib/core/errors/storage_exceptions.dart`; wrap `FileSystemException` and root-resolution failures in it. Input stream errors (for example `StateError`) are rethrown unchanged after temporary-file cleanup.
- Do not wire the adapter into `NexorApp` or `main.dart` yet: no feature currently consumes `FileStore`. No Storage Access Framework, external storage, encryption, or backup integration is added.

## Dependency admission checklist

- **Exact need:** obtain the Android app-private directory for persistent binary storage. `dart:io` has no API to discover that directory on Android; a custom Kotlin `MethodChannel` would add native code and channel mocks without better capability, while the official Flutter plugin already has a small, single-purpose resolve-path API and an existing transitive footprint.
- **Maintenance/release activity:** maintained in `github.com/flutter/packages` by the Flutter team. Resolved versions are `path_provider 2.1.7`, `path_provider_android 2.3.2`, and `path_provider_foundation 2.6.1`; Android `2.3.x` uses JNI (`jni`, `jni_flutter`) instead of the removed `PathUtils` helper.
- **License:** BSD-3-Clause (Flutter Authors for `path_provider*`; Dart project authors for `jni_flutter 1.1.1`).
- **Android/Flutter compatibility:** resolved `path_provider 2.1.7` and `path_provider_android 2.3.2` require Flutter >= 3.47.0 and Dart ^3.13.0; validated toolchain is Flutter 3.47.8 / Dart 3.13.7. The project adds no Android permissions and keeps Flutter default SDK levels. Android build/runtime validation status is recorded under Validation notes.
- **Offline/local behavior:** fully local. The plugin only resolves directory paths; project code performs no network calls and stores data in the app's private `filesDir` until clear-data/uninstall. Android auto-backup includes app-private files by default, so sensitive data should not be stored here without an explicit backup policy.
- **Memory/binary impact:** four new lock entries (`path_provider`, `path_provider_android`, `path_provider_foundation`, `jni_flutter`); total resolved packages increase from 56 to 60. Writes stream chunks with backpressure rather than buffering a file in Dart memory, and atomic replacement needs temporary space roughly equal to the new file while the old file still exists. APK size impact is unmeasured.
- **Security posture:** app-private but unencrypted; secrets remain out of scope (use Keystore-backed secure storage later). Traversal is blocked by `StoragePath` before reaching the adapter and by resolving segments beneath the injected root; symlinks are not followed for type checks or listings. Temporary files are isolated under the root's `.nexor-tmp` directory and cleaned on handled failures. This task does not add user-selected SAF access.
- **Alternatives considered:** dependency-free custom Kotlin channel returning `filesDir` (deferred; more native surface with no device validation); `Directory.systemTemp` or current working directory (not a persistent app-private location); `getApplicationDocumentsDirectory()` (on Android maps to `getDir("flutter")`, a separate directory intended for user-generated data; support directory maps directly to `filesDir`); `getExternalStorageDirectory`/SAF (wrong boundary for internal managed copies; SAF remains the future user import/export boundary); `package:path` (unneeded because `StoragePath` already splits segments and `Platform.pathSeparator` is sufficient); SQLite/Drift (metadata, not binary file storage).
- **Tests proving integration:** 12 adapter tests in `test/platform/storage/file_system_file_store_test.dart` exercise the real `dart:io` implementation against temporary directories via an injected root resolver. Full suite: 84 tests pass.

## Consequences

- A persistent, streaming, app-private `FileStore` implementation now exists alongside the in-memory double. Features that use it must still preserve originals by choosing separate paths, and backup, cache eviction, storage accounting, and quota behavior remain future work.
- The app graph adds another official plugin; upgrades must respect Dart >= 3.13 / Flutter >= 3.47 for the resolved versions pinned in `pubspec.lock`.
- `StorageIoException` becomes part of the typed storage failure hierarchy. Callers can distinguish not-found, invalid-path, and underlying I/O failures.
- Missing parents are created by writes; reads/deletes remain strict and listing is non-strict for missing directories. `.nexor-tmp` is an internal staging directory under the root and should be excluded from any future backup or cleanup logic that treats user data selectively.
- No feature, DI, or app-root integration is implied. An app-wide composition root for `FileStore` should be added when the first consuming feature is authorized.

## Validation notes

- `dart format --output=none --set-exit-if-changed .` passed; `flutter analyze` passed with no issues; `flutter test -r expanded` passed (84 tests).
- `flutter build apk --debug` failed in this environment: the first attempt ended after 820.5s because Gradle task `:gradle:compileKotlin` could not download `kotlin-compiler-embeddable-2.2.21.jar` from Maven Central (`Read timed out`). Flutter's automatic retry also remained blocked on network downloads and was stopped after roughly 15 minutes; no APK was produced. The failure occurred while building Flutter tooling's `:gradle` plugin before app dependency compilation, so it is an environment/network limitation rather than evidence about `path_provider_android 2.3.2`; Android runtime behavior and on-device persistence remain unverified (no device/emulator was available).
