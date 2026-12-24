# Blockers

## Open blockers

None for product/architecture work. Note that pushing this environment requires `git -c http.version=HTTP/1.1 push ...`; default HTTP/2 attempts failed to connect to GitHub even though plain HTTPS requests worked.

## Deferred / not authorized

- SETTINGS-002 changes are not yet committed or pushed; the user's last commit/push authorization covered STORAGE-002 (`3884bc5`).
- Remote CI results for commits `bbf2f29`, `4c7c9de`, `d72d6d5`, and `3884bc5` have not been verified (GitHub API requests timed out in this environment).
- `flutter build apk --debug` did not complete within 900s during Gradle `assembleDebug` in an earlier attempt (no error reported before timeout, no APK produced); Android runtime behavior of the `shared_preferences` plugin/DataStore persistence and the wired Settings screen has not been validated on-device.
- Haptic-feedback and animation preferences are saved only; they are not yet enforced by platform feedback, transitions, or global animation behavior.
- Dynamic color remains a disabled placeholder; Android wallpaper-color support and system-bar appearance are not implemented.
- Concrete document database/file-access adapters (database, Android SAF/app-private files, Keystore secure storage) are not implemented and their packages/design require review.
- Routing/deep links, app-wide state management, dependency injection, and error reporting conventions are not yet chosen or implemented beyond the settings-scoped controller and constructor injection.
- Package choices for editor, PDF, OCR, office formats, background execution, and secure storage require task-specific compatibility/license review before adoption.
- Release signing is not configured; the generated Android release build type still uses debug signing as a placeholder.
- No Android device/emulator was connected during validation, so an on-device build/run was not validated.
- The Android launcher icon is the default Flutter placeholder; NEXOR branding is deferred.
- Custom fonts and Expressive-specific component variants are deferred.
- Product features (document library, import, reader, editor, extraction/OCR, scanner, translator, AI) are intentionally unimplemented.

## Environment warnings observed (non-blocking)

- `dart` on PATH resolves to a WinGet-installed Dart SDK instead of `C:\flutter\bin`; use the Flutter-managed Dart or adjust PATH.
- Two `adb` binaries exist (`%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe` and `C:\Users\minkh\platform-tools\adb.exe`).
- Visual Studio is not installed; irrelevant to the Android-only target.
- Git push/ls-remote to GitHub fails with default HTTP/2 ("Failed to connect to github.com:443"); `git -c http.version=HTTP/1.1 ...` succeeds. GitHub API/curl requests were intermittently timing out.
- `flutter build apk --debug` timed out during Gradle with no completion after 900s in this environment; Gradle dependency/build performance is unverified.
- The first combined `flutter test` run after adding `shared_preferences` timed out at the shell limit before producing test output; targeted and full reruns passed.
- `HomePage` contains an indeterminate `LinearProgressIndicator`, so `pumpAndSettle` never settles while the shell keeps that page alive in its `IndexedStack`; use bounded pumps in widget tests that pump the full app.
