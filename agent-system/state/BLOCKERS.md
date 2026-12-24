# Blockers

## Open blockers

None for product/architecture work. Note that pushing this environment requires `git -c http.version=HTTP/1.1 push ...`; default HTTP/2 attempts failed to connect to GitHub even though plain HTTPS requests worked.

## Deferred / not authorized

- DOCUMENT-001 and DOCUMENT-002 are committed and pushed through `d89787d` (`main`). DOCUMENT-003 changes are uncommitted and unpushed; commit/push requires separate user authorization.
- Remote CI results for commits `bbf2f29`, `4c7c9de`, `d72d6d5`, `3884bc5`, `4ace9f8`, `2ed603b`, `78919bc`, and `d89787d` have not been verified (GitHub API requests timed out in this environment).
- The canonical document model v1 supports only paragraph blocks and text runs; tables/cells, images/figures, equations, styles, layout geometry, links, annotations, extraction confidence/source coordinates, and schema migrations are not implemented. The JSON codec operates on complete strings with no payload-size limit or streaming path, and document construction/decoding materializes the whole document in memory; large-document performance is unmeasured.
- The document model/codec, `FileStoreDocumentRepository`, and `DocumentLibraryController` are not wired into the runtime app or any UI. The library controller keeps the full sorted document list in memory, serializes mutations only within one controller instance, and has no optimistic editing/rollback beyond not applying failed repository results, pagination, search, sorting controls, or database/index.
- The documents feature has no presentation slice: failed `load`/`refresh` retains the last loaded list alongside `status == error`, mutations run only while `status == ready`, and no UI ownership/disposal wiring exists.
- `FileSystemFileStore` is not wired into `NexorApp`/`main.dart` or any runtime feature yet (its only consumer is the documents data layer/tests); there is no app-wide composition root for `FileStore`, no managed path convention (originals/working/derived), no backup/restore, cache eviction, storage accounting, or quota policy.
- `.nexor-tmp` staging leftovers after a process crash are not swept; backup/cleanup logic must treat that directory as internal and exclude it from user data.
- Android debug APK build/runtime behavior of `FileSystemFileStore`, the `path_provider_android 2.3.2` JNI implementation, and the preferences adapter has not been validated on-device. The STORAGE-003 `flutter build apk --debug` attempt failed after 820.5s with a Maven Central read timeout downloading `kotlin-compiler-embeddable-2.2.21.jar` during Flutter's `:gradle:compileKotlin` task; an automatic retry also stalled on network downloads and was stopped; no APK was produced. See the STORAGE-003 handoff for details.
- `path_provider` resolved versions (`path_provider 2.1.7`, `path_provider_android 2.3.2`, `path_provider_foundation 2.6.1`) require Flutter >= 3.47.0 / Dart ^3.13.0; upgrades must keep toolchain compatibility. `jni_flutter 1.1.1` is newly added transitively.
- Haptic-feedback and animation preferences are saved only; they are not yet enforced by platform feedback, transitions, or global animation behavior.
- Dynamic color remains a disabled placeholder; Android wallpaper-color support and system-bar appearance are not implemented.
- No document database adapter (e.g., SQLite/Drift) and no Storage Access Framework import/export are implemented; their packages/design require review. Secure storage (Keystore-backed) is also absent.
- Routing/deep links, app-wide state management, dependency injection, and error reporting conventions are not yet chosen or implemented beyond the settings-scoped controller and constructor injection.
- Package choices for editor, PDF, OCR, office formats, background execution, and secure storage require task-specific compatibility/license review before adoption.
- Release signing is not configured; the generated Android release build type still uses debug signing as a placeholder.
- No Android device/emulator was connected during validation, so an on-device build/run was not validated.
- The Android launcher icon is the default Flutter placeholder; NEXOR branding is deferred.
- Custom fonts and Expressive-specific component variants are deferred.
- Product features (document library UI/runtime wiring, import, reader, editor, extraction/OCR, scanner, translator, AI) are intentionally unimplemented.

## Environment warnings observed (non-blocking)

- `dart` on PATH resolves to a WinGet-installed Dart SDK instead of `C:\flutter\bin`; use the Flutter-managed Dart or adjust PATH.
- Two `adb` binaries exist (`%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe` and `C:\Users\minkh\platform-tools\adb.exe`).
- Visual Studio is not installed; irrelevant to the Android-only target.
- Git push/ls-remote to GitHub fails with default HTTP/2 ("Failed to connect to github.com:443"); `git -c http.version=HTTP/1.1 ...` succeeds. GitHub API/curl requests were intermittently timing out.
- Gradle/Android builds are slow in this environment; see the latest STORAGE-003 handoff for debug APK build outcome.
- The first combined `flutter test` run after adding `shared_preferences` timed out at the shell limit before producing test output; targeted and full reruns passed. STORAGE-003's full suite (84 tests at the time) and DOCUMENT-001's full suite (143 tests) completed normally.
- `HomePage` contains an indeterminate `LinearProgressIndicator`, so `pumpAndSettle` never settles while the shell keeps that page alive in its `IndexedStack`; use bounded pumps in widget tests that pump the full app.
