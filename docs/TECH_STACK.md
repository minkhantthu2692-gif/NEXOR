# Technical Stack Baseline

Initial minimal scaffold deliberately avoids committing to large third-party dependencies before compatibility review.

## Validated foundation baseline (FOUNDATION-001)

- Flutter 3.47.8 (stable), Dart 3.13.7, DevTools 2.60.0.
- Dart SDK constraint: `>=3.5.0 <4.0.0` (minimum required by `flutter_lints ^5.0.0`).
- Android SDK: platform android-37.1, build-tools 36.0.0; Java from Android Studio JBR (OpenJDK 25).
- Generated Android platform scaffolding: Gradle 9.3.1, Android Gradle Plugin 9.1.0, Kotlin 2.4.0.
- Android identity: namespace/applicationId `com.nexor.universal_document_studio`; display label `NEXOR`.
- Dart package name: `universal_document_studio` (kept for import stability; not user-facing).
- Runtime dependencies: Flutter SDK + `shared_preferences ^2.5.6` (ADR-011; pulls `shared_preferences_android 2.5.5` and transitive federated/native helper packages) + `path_provider ^2.1.6` (ADR-013; resolves `path_provider 2.1.7`, `path_provider_android 2.3.2` (JNI-based), `path_provider_foundation 2.6.1`, and `jni_flutter 1.1.1`; 60 packages total in `pubspec.lock`). Resolved `path_provider*` versions require Flutter >= 3.47.0 / Dart ^3.13.0. Dev dependencies: `flutter_test`, `flutter_lints ^5.0.0`, `shared_preferences_platform_interface ^2.4.2` (test fake for the async preferences platform).
- `compileSdk`, `minSdk`, and `targetSdk` use Flutter defaults via the Flutter Gradle plugin.
- No state-management, routing, database, secure-storage, background, or AI package has been admitted yet beyond the preferences and path plugins.
- Design system: centralized Material 3 tokens and theme in `lib/design_system/` (`NexorTheme`, `NexorColors`, `NexorTypography`, spacing/radii/motion/breakpoint tokens), delivered by `THEME-001` and `APP-002`.
- Storage/file-access contracts: pure-Dart `FileStore`, `KeyValueStore`, `StoragePath`, typed `StorageException`s and in-memory test doubles in `lib/core/` (STORAGE-001); `StorageIoException` added for adapter I/O failures (STORAGE-003). No document database or SAF package has been adopted yet.
- App-private file storage: `FileSystemFileStore` implements `FileStore` over `dart:io` rooted at `path_provider`'s `getApplicationSupportDirectory()` (Android `Context.getFilesDir()`), with streaming reads/writes, staged atomic replacement, typed errors, and 12 `dart:io` temp-directory tests (STORAGE-003; ADR-013). Consumed by `FileStoreDocumentRepository` in the documents data layer and repository integration tests, and wired into the runtime app through `lib/main.dart` (DOCUMENT-004).
- Canonical document model: pure-Dart v1 core and strict JSON codec in `lib/features/documents/` (DOCUMENT-001; ADR-014) covering document identity/metadata, provenance, pages/sections, paragraphs, text runs, unmodifiable entity collections, typed `DocumentException`s, invariant validation, UTC timestamps, and `DocumentJsonCodec` schema version 1 (`encode`/`toJson`/`decode`). No Flutter/platform/storage imports and no package added; 59 unit tests (33 domain, 26 codec). No editor UI or import/export engine yet.
- Document persistence: pure-Dart `DocumentRepository` contract and `FileStoreDocumentRepository` over `FileStore` + `DocumentJsonCodec` in `lib/features/documents/` (DOCUMENT-002; ADR-015), with typed repository errors, hex-encoded per-document JSON files (`documents/doc-<hex id>.json`), 120-byte ID limit, canonical JSON encoding, and 29 repository tests (including real `FileSystemFileStore` temp-directory integration). A pure-Dart `DocumentLibraryController` (`application/document_library_controller.dart`; DOCUMENT-003; ADR-016) manages load/refresh/read/create/save/delete states over `DocumentRepository` with typed `DocumentOperationException` wrapping and 22 unit tests. DOCUMENT-004 delivered a read-only Material 3 `DocumentLibraryPage` on the Home destination plus `NexorApp`/`main.dart` wiring (ADR-017) that renders loading/error/empty/list/stale-refresh states, with Retry and a "Refresh documents" app-bar action; it adds 8 page widget tests and 4 app wiring tests. DOCUMENT-005 (ADR-018) adds pure-Dart `NewDocumentFactory` (generated ID, UTC timestamps, created provenance, one empty section), a Material 3 title-prompt `AlertDialog`, and a Home extended FAB wired to `DocumentLibraryController.create` with non-destructive SnackBars; it adds 4 factory unit tests, 4 page widget tests, and 1 app integration test. DOCUMENT-006 (ADR-019) adds a read-only `DocumentViewerPage` opened from tappable Home library cards, loading through `DocumentLibraryController.loadDocument` with loading/typed-error/Retry/empty-content states, metadata, section titles, and paragraph text, plus shared provenance display helpers; it adds 4 page viewer widget tests and 1 app integration test. DOCUMENT-007 (ADR-020) adds pure-Dart `DocumentRenamer`, a prefilled Material 3 rename `AlertDialog`, and a viewer app-bar rename action saved through `DocumentLibraryController.save` with busy, success, and typed-error handling; it adds 4 renamer unit tests, 4 page widget tests, and 1 app integration test. DOCUMENT-008 (ADR-021) adds a destructive Material 3 delete-confirmation `AlertDialog` naming the document and a viewer app-bar delete action calling `DocumentLibraryController.delete`, with busy-state progress, pop-to-library on success, and typed failure handling; it adds 4 page widget tests and 1 app integration test. DOCUMENT-009 (ADR-022) adds a viewer app-bar table-of-contents action and Material 3 modal bottom sheet for titled visible sections, scrolling to the selected section with `Scrollable.ensureVisible` and existing motion tokens; it adds 3 page widget tests. DOCUMENT-010 (ADR-023) adds a viewer app-bar search action and Material 3 `SearchBar` panel for case-insensitive paragraph substring matching, match counts, previous/next wrap-around, and clear/empty-query/no-match states; it adds 3 page widget tests. DOCUMENT-011 (ADR-024) adds read-only matched-text highlighting and current-match emphasis using themed container/on-container roles plus a bold current-match cue while preserving paragraph-level counts, navigation, and clear/no-match states; it adds 1 page widget test (241 total). No database/index, migrations, content editor, full reader beyond paragraph display with titled-section navigation and paragraph search with highlighting, or import/export engine yet.
- Settings persistence baseline: typed `AppSettings` domain model and `KeyValueSettingsRepository` storing schema-versioned JSON over `KeyValueStore` in `lib/features/settings/` (SETTINGS-001). `SharedPreferencesKeyValueStore` implements `KeyValueStore` over `SharedPreferencesAsync` in `lib/platform/storage/` (STORAGE-002).
- Settings application/UI: pure-Dart `SettingsController` (listeners, loading/ready/error states, optimistic saves with revert, explicit reset-to-defaults recovery) and Material 3 `SettingsPage` (theme-mode selector applied globally through `NexorApp`; disabled Dynamic color placeholder; persisted haptic/animation preferences not yet enforced) delivered by SETTINGS-002 using manual constructor wiring from `lib/main.dart`; no state-management/DI package added.
- CI: GitHub Actions workflow `.github/workflows/ci.yml` (Flutter 3.47.8) runs pub get, format check, analyze, and test on push/PR to `main` and manual dispatch; remote run status has not been verified from this environment.

| Area | Baseline direction |
|---|---|
| UI / app | Flutter stable, Dart |
| Native Android | Kotlin when platform integration is required |
| UI system | Flutter Material 3, custom Material Expressive-aligned design system |
| Document model | Pure-Dart versioned canonical model v1 core + strict JSON codec (DOCUMENT-001); local file-backed `DocumentRepository` over `FileStore` (DOCUMENT-002); pure-Dart `DocumentLibraryController` (DOCUMENT-003); Material 3 Home library page and runtime wiring (DOCUMENT-004); pure-Dart `NewDocumentFactory` and title-prompt local creation UI (DOCUMENT-005); read-only paragraph document viewer pushed from tappable library cards (DOCUMENT-006); pure-Dart `DocumentRenamer` and viewer title-rename prompt saved through the controller (DOCUMENT-007); destructive delete-confirmation dialog and viewer delete action saved through the controller (DOCUMENT-008); Material 3 titled-section contents bottom sheet that scrolls the viewer to a selected section (DOCUMENT-009); read-only in-viewer paragraph search with match count, next/previous navigation, and match highlighting (DOCUMENT-010, DOCUMENT-011) |
| State | Evaluate Riverpod or equivalent (not yet adopted; SETTINGS-002 uses a minimal pure-Dart settings controller, and DOCUMENT-003 through DOCUMENT-011 add and wire a pure-Dart document library controller, creation factory, document renamer, delete confirmation dialog, and viewer presentation with local contents navigation and paragraph search with match highlighting owned/injected at the app root) |
| Routing | Evaluate go_router or equivalent (not yet adopted; APP-001 uses in-shell `IndexedStack` state; DOCUMENT-006 pushes a single `MaterialPageRoute` for the document viewer; DOCUMENT-007 adds title rename, DOCUMENT-008 adds deletion, DOCUMENT-009 opens an in-viewer Material 3 contents bottom sheet, DOCUMENT-010 adds an inline read-only search panel, and DOCUMENT-011 highlights matched text and the current match in that panel; no deep links) |
| Database | SQLite with a typed Dart layer such as Drift, after review (not yet adopted) |
| Secure secrets | Android Keystore-backed secure storage adapter |
| File access | Android Storage Access Framework |
| Background | WorkManager / foreground service / isolates according to task |
| Tests | Dart unit, Flutter widget, integration, Android device tests |

## Dependency admission checklist

Before adding a package, record:
- exact feature need and why SDK/native implementation is insufficient;
- maintenance and release activity;
- license compatibility;
- Android API compatibility;
- offline/local behavior;
- memory and binary-size impact;
- security posture and transitive dependencies;
- alternatives considered;
- tests proving integration.

Do not add a dependency just because it is popular.
