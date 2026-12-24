# Roadmap

Phases are planning groups, not authorization to execute. Each implementation task requires a separate explicit user instruction. Completing one task never authorizes the next.

0. Repository and Flutter foundation; agent workflow; CI and quality gates.
   - Status: foundation validated by `FOUNDATION-001` (Git remote, Flutter/Android scaffold, NEXOR app identity, layer skeleton, quality gates run locally). CI configured by `FOUNDATION-002` (`.github/workflows/ci.yml`); remote CI run pending first authorized push.
1. App shell, design tokens, Material theme foundation.
   - Status: design-token and Material 3 theme foundation delivered by `THEME-001` (`lib/design_system/`); Material 3 app shell and destination navigation delivered by `APP-001` (`lib/app/`); adaptive `NavigationBar`/`NavigationRail` layout delivered by `APP-002`. Dynamic color, custom fonts, and product screens remain deferred.
2. Local storage, file access, settings persistence, backup foundations.
   - Status: storage and file-access contracts plus in-memory test doubles delivered by `STORAGE-001`; typed settings model and `KeyValueStore`-backed repository with schema-versioned JSON delivered by `SETTINGS-001`; persistent `SharedPreferencesKeyValueStore` adapter over `SharedPreferencesAsync` and dependency admission for `shared_preferences` delivered by `STORAGE-002` (ADR-011); settings controller, Material 3 Settings screen, and app-root wiring delivered by `SETTINGS-002` (ADR-012; theme mode applied globally, explicit loading/error/reset states, dynamic color disabled placeholder, haptics/animations persisted but not yet enforced); persistent app-private `FileSystemFileStore` adapter over `dart:io`/`path_provider` with dependency admission delivered by `STORAGE-003` (ADR-013; streaming reads/writes, staged atomic replacement, typed `StorageIoException`, tests; not yet wired to a feature). A document database adapter, Storage Access Framework import/export, backup, and restore remain.
3. Canonical document model and import/export contracts.
   - Status: canonical document model v1 core and strict schema-versioned JSON codec delivered by `DOCUMENT-001` (ADR-014; document identity/metadata, provenance, pages/sections, paragraphs, text runs; pure Dart; invariant validation, typed exceptions, deep equality, 59 unit tests). Still missing: additional block types (tables, images/figures, equations), styles/layout/links/annotations, extraction confidence/source coordinates, migration layer, document repository/persistence, and import/export engine contracts. The rest of the phase remains unimplemented.
4. Reader and document navigation.
5. Extraction and OCR pipeline.
6. Custom editor engine and document rendering.
7. Background task orchestration, notifications, recovery.
8. BYOK provider infrastructure and model discovery.
9. Assistant, translator, AI-assisted editing, image generation adapters.
10. Scanner, TTS, browser integration, utilities.
11. Performance, accessibility, security, compatibility, release.

Each phase must be decomposed into small tasks with acceptance criteria. Do not automatically execute a phase or roadmap item.
