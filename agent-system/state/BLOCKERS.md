# Blockers

## Open blockers

None for product/architecture work. Note that pushing this environment requires `git -c http.version=HTTP/1.1 push ...`; default HTTP/2 attempts failed to connect to GitHub even though plain HTTPS requests worked.

## Deferred / not authorized

- STORAGE-002 changes are not yet committed or pushed; the user's last commit/push authorization covered SETTINGS-001 (`d72d6d5`).
- Remote CI results for commits `bbf2f29`, `4c7c9de`, and `d72d6d5` have not been verified (GitHub API requests timed out in this environment).
- `flutter build apk --debug` did not complete within 900s during Gradle `assembleDebug` (no error reported before timeout, no APK produced); Android runtime behavior of the new `shared_preferences` plugin/DataStore persistence is unvalidated on-device.
- Concrete document database/file-access adapters (database, Android SAF/file system, Keystore secure storage) are not implemented and their packages/design require review.
- Settings UI, settings application/controller layer, and app-root wiring of persisted settings are not implemented.
- Routing/deep links, state management, dependency injection, and error reporting conventions are not yet chosen or implemented.
- Package choices for editor, PDF, OCR, office formats, background execution, and secure storage require task-specific compatibility/license review before adoption.
- Release signing is not configured; the generated Android release build type still uses debug signing as a placeholder.
- No Android device/emulator was connected during validation, so an on-device build/run was not validated.
- The Android launcher icon is the default Flutter placeholder; NEXOR branding is deferred.
- Dynamic wallpaper color, custom fonts, and Expressive-specific component variants are deferred.
- Product features (document library, import, reader, editor, extraction/OCR, scanner, translator, AI) are intentionally unimplemented.

## Environment warnings observed (non-blocking)

- `dart` on PATH resolves to a WinGet-installed Dart SDK instead of `C:\flutter\bin`; use the Flutter-managed Dart or adjust PATH.
- Two `adb` binaries exist (`%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe` and `C:\Users\minkh\platform-tools\adb.exe`).
- Visual Studio is not installed; irrelevant to the Android-only target.
- Git push/ls-remote to GitHub fails with default HTTP/2 ("Failed to connect to github.com:443"); `git -c http.version=HTTP/1.1 ...` succeeds. GitHub API/curl requests were intermittently timing out.
- `flutter build apk --debug` timed out during Gradle with no completion after 900s in this environment; Gradle dependency/build performance is unverified.
- The first combined `flutter test` run after adding `shared_preferences` timed out at the shell limit before producing test output; targeted and full reruns passed.
