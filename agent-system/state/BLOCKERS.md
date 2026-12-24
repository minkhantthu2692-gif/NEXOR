# Blockers

## Open blockers

None. `FOUNDATION-001`, `FOUNDATION-002`, `THEME-001`, and `APP-001` are complete.

## Deferred / not authorized

- No commit or push has been performed; therefore the CI workflow has not yet executed on GitHub and the remote repository does not contain this work yet.
- Adaptive shell layout (for example `NavigationRail` on wide screens), routing/deep links, state management, dependency injection, and error reporting conventions are not yet chosen or implemented.
- Package choices for editor, PDF, OCR, office formats, database, background execution, and secure storage require task-specific compatibility/license review before adoption.
- Release signing is not configured; the generated Android release build type still uses debug signing as a placeholder.
- No Android device/emulator was connected during validation, so an on-device build/run was not validated.
- The Android launcher icon is the default Flutter placeholder; NEXOR branding is deferred.
- Dynamic wallpaper color, custom fonts, and Expressive-specific component variants are deferred.
- Product features (document library, import, reader, editor, extraction/OCR, scanner, translator, AI) are intentionally unimplemented.

## Environment warnings observed (non-blocking)

- `dart` on PATH resolves to a WinGet-installed Dart SDK instead of `C:\flutter\bin`; use the Flutter-managed Dart or adjust PATH.
- Two `adb` binaries exist (`%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe` and `C:\Users\minkh\platform-tools\adb.exe`).
- Visual Studio is not installed; irrelevant to the Android-only target.
