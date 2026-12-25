# Roadmap

Phases are planning groups, not authorization to execute. Each implementation task requires a separate explicit user instruction. Completing one task never authorizes the next.

0. Repository and Flutter foundation; agent workflow; CI and quality gates.
   - Status: foundation validated by `FOUNDATION-001` (Git remote, Flutter/Android scaffold, NEXOR app identity, layer skeleton, quality gates run locally). CI configured by `FOUNDATION-002` (`.github/workflows/ci.yml`); remote CI run pending first authorized push.
1. App shell, design tokens, Material theme foundation.
   - Status: design-token and Material 3 theme foundation delivered by `THEME-001` (`lib/design_system/`); Material 3 app shell and destination navigation delivered by `APP-001` (`lib/app/`); adaptive `NavigationBar`/`NavigationRail` layout delivered by `APP-002`. Dynamic color, custom fonts, and product screens remain deferred.
2. Local storage, file access, settings persistence, backup foundations.
   - Status: storage and file-access contracts plus in-memory test doubles delivered by `STORAGE-001`; typed settings model and `KeyValueStore`-backed repository with schema-versioned JSON delivered by `SETTINGS-001`; persistent `SharedPreferencesKeyValueStore` adapter over `SharedPreferencesAsync` and dependency admission for `shared_preferences` delivered by `STORAGE-002` (ADR-011); settings controller, Material 3 Settings screen, and app-root wiring delivered by `SETTINGS-002` (ADR-012; theme mode applied globally, explicit loading/error/reset states, dynamic color disabled placeholder, haptics/animations persisted but not yet enforced); persistent app-private `FileSystemFileStore` adapter over `dart:io`/`path_provider` with dependency admission delivered by `STORAGE-003` (ADR-013; streaming reads/writes, staged atomic replacement, typed `StorageIoException`, tests; runtime wiring landed through the document repository/library in DOCUMENT-004). A document database adapter, Storage Access Framework import/export, backup, and restore remain.
3. Canonical document model and import/export contracts.
   - Status: canonical document model v1 core and strict schema-versioned JSON codec delivered by `DOCUMENT-001` (ADR-014; document identity/metadata, provenance, pages/sections, paragraphs, text runs; pure Dart; invariant validation, typed exceptions, deep equality, 59 unit tests); pure-Dart `DocumentRepository` contract and `FileStoreDocumentRepository` local persistence over `FileStore` + `DocumentJsonCodec` delivered by `DOCUMENT-002` (ADR-015; hex-encoded per-document JSON files, typed errors, 120-byte ID limit, 29 tests including real `FileSystemFileStore` integration; wired into the runtime app by `DOCUMENT-004`); pure-Dart `DocumentLibraryController` delivered by `DOCUMENT-003` (ADR-016; load/refresh/read/create/save/delete state over `DocumentRepository`, sorted unmodifiable in-memory list, typed `DocumentException`/`DocumentOperationException` failure handling, 22 tests); read-only Material 3 document library on the Home destination and runtime wiring delivered by `DOCUMENT-004` (ADR-017; `main.dart` composes `FileSystemFileStore` → `FileStoreDocumentRepository` → `NexorApp`-owned `DocumentLibraryController` → `DocumentLibraryPage`; startup load, loading/error/empty/list/stale-refresh states, typed error guidance, Retry, and "Refresh documents" app-bar action; obsolete placeholder `HomePage` removed; 8 page widget tests + 4 app wiring tests). Still missing: create/delete/open UI, reader/editor, import/export UI and engine contracts, additional block types (tables, images/figures, equations), styles/layout/links/annotations, extraction confidence/source coordinates, migration layer, and database/index. The rest of the phase remains unimplemented.
4. Reader and document navigation.
5. Extraction and OCR pipeline.
6. Custom editor engine and document rendering.
7. Background task orchestration, notifications, recovery.
8. BYOK provider infrastructure and model discovery.
9. Assistant, translator, AI-assisted editing, image generation adapters.
10. Scanner, TTS, browser integration, utilities.
11. Performance, accessibility, security, compatibility, release.

Each phase must be decomposed into small tasks with acceptance criteria. Do not automatically execute a phase or roadmap item.
