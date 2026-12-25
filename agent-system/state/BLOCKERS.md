# Blockers

## Open blockers

None for product/architecture work. Note that pushing from this environment requires `git -c http.version=HTTP/1.1 push ...`; default HTTP/2 attempts previously failed to connect to GitHub even though plain HTTPS requests worked.

## Deferred / not authorized

- `DOCUMENT-001` through `DOCUMENT-006` are committed and pushed through `9393629` (`main`). `DOCUMENT-007` changes are uncommitted and unpushed; commit/push requires separate user authorization.
- Remote CI results for commits through `9393629` have not been verified in this environment.
- No Android device/emulator was attached (`adb devices -l` was empty). `flutter build apk --debug --target-platform android-arm64` succeeded and produced `build/app/outputs/flutter-apk/app-debug.apk` (100,442,239 bytes), but installation and on-device runtime behavior were not validated.
- The Home document library supports listing, creating new empty documents from a title prompt, and opening a document viewer from tappable cards. The viewer loads one document through `DocumentLibraryController.loadDocument`, displays title, authors, provenance, localized updated date, section titles, and paragraph text (or empty-content guidance) with loading/typed-error/Retry/back states, and offers a title-only rename action when the library is ready. There is no delete UI, content editor, full reader (TOC, section/page navigation, search, zoom, annotations, share/export/import), AI, or cloud sync. Controller `save` is now exercised by rename; `delete` remains unexercised by the UI.
- The viewer reads the selected document once on open and on Retry; it does not auto-refresh if storage changes while open. It is pushed as a full-screen `MaterialPageRoute` (hiding the shell navigation), has no deep link/route integration, skips paragraphs with empty run lists, and keeps content read-only. Viewer error states offer only Retry and expose no paths/content/destructive recovery.
- Rename availability requires `DocumentLibraryController.status == ready`, so the action is hidden when the viewer is opened from a retained-card stale-refresh error or during viewer loading/error. Unchanged trimmed titles close the prompt without saving. Saving is not optimistic and serializes only within one controller instance; there is no external-writer conflict detection, and leaving the viewer while a rename is pending still lets the controller finish without local feedback. Rename updates only metadata title and UTC `updatedAt`; IDs, file names, provenance, authors, pages, sections, and blocks are preserved. There is no title-length cap beyond non-blank validation.
- Creation is available only when the library is `ready`; the FAB is disabled while mutating and hidden during loading/error/stale-error states. Creation success/failure is reported through a transient SnackBar, while `DocumentLibraryController.operationError` remains set until the next operation; there is no inline retry action for a failed creation. Titles are trimmed, and the new document has one empty section with no block-editing UI.
- The canonical document model v1 supports only paragraph blocks and text runs; tables/cells, images/figures, equations, styles, layout geometry, links, annotations, extraction confidence/source coordinates, and schema migrations are not implemented. The JSON codec operates on complete strings with no payload-size limit or streaming path, and document construction/decoding materializes the whole document in memory; large-document performance is unmeasured.
- Any corrupt, malformed, or unsupported-schema document fails the entire library load (existing repository semantics) and surfaces the error state. The UI offers only Retry/reload and preserves the files; there is no reset/delete recovery.
- The library controller and page keep the full sorted document list in memory. Mutations serialize only within one controller instance; there is no optimistic editing/rollback beyond not applying failed repository results, and no database/index.
- `FileStoreDocumentRepository` and `FileSystemFileStore` are wired into the runtime app for the library, but there is no managed path convention (originals/working/derived), backup/restore, cache eviction, storage accounting, or quota policy. `.nexor-tmp` staging leftovers after a process crash are not swept.
- `FileSystemFileStore` is app-private but unencrypted; Android Storage Access Framework import/export, secure storage (Keystore-backed), sync, and cloud adapters are absent.
- Android/Gradle build caches are local; `android/.kotlin/` may appear as an untracked empty cache directory and should be left alone.
- `path_provider` resolved versions (`path_provider 2.1.7`, `path_provider_android 2.3.2`, `path_provider_foundation 2.6.1`) require Flutter >= 3.47.0 / Dart ^3.13.0; upgrades must keep toolchain compatibility. `jni_flutter 1.1.1` is newly added transitively.
- Haptic-feedback and animation preferences are saved only; they are not enforced by platform feedback, transitions, or global animation behavior.
- Dynamic color remains a disabled placeholder; Android wallpaper-color support and system-bar appearance are not implemented.
- Routing/deep links, app-wide state management, dependency injection, and error reporting conventions are not yet chosen or implemented beyond the settings/documents controllers and constructor injection.
- Package choices for editor, PDF, OCR, office formats, background execution, and secure storage require task-specific compatibility/license review before adoption.
- Release signing is not configured; the generated Android release build type still uses debug signing as a placeholder.
- The Android launcher icon is the default Flutter placeholder; NEXOR branding, custom fonts, and Expressive-specific component variants beyond SDK defaults are deferred.

## Environment warnings observed (non-blocking)

- `dart` on PATH resolves to a WinGet-installed Dart SDK instead of Flutter's SDK; use the Flutter-managed Dart or adjust PATH.
- Two `adb` binaries exist: one in the Android SDK platform-tools and another in the user profile; use the SDK one explicitly when needed.
- Visual Studio is not installed; irrelevant to the Android-only target.
- Git push/ls-remote to GitHub can fail with default HTTP/2; `git -c http.version=HTTP/1.1 ...` succeeded previously.
- Gradle/Android builds are slow in this environment; prior Maven Central download timeouts occurred before the successful DOCUMENT-004 through DOCUMENT-007 arm64 debug builds.
- The obsolete `HomePage` indeterminate progress indicator was removed in DOCUMENT-004, so full-app widget tests no longer avoid `pumpAndSettle` solely because of that page; tests use bounded pumps while a library load, creation mutation, viewer document read, or rename save is pending.
