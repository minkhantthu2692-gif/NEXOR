# Blockers

## Open blockers

None for product/architecture work. Note that pushing this environment requires `git -c http.version=HTTP/1.1 push ...`; default HTTP/2 attempts failed to connect to GitHub even though plain HTTPS requests worked.

## Deferred / not authorized

- SETTINGS-001 changes are not yet committed or pushed; the user's last commit/push authorization covered APP-002 and STORAGE-001 (`4c7c9de`).
- Remote CI results for commits `bbf2f29` and `4c7c9de` have not been verified (GitHub API requests timed out in this environment).
- Concrete persistent storage adapters (database, preferences/DataStore, Android SAF/file system, Keystore secure storage) are not implemented and their packages require dependency review.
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
