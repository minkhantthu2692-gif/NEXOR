# Architecture

## Architectural style

Feature-first Clean Architecture with dependency inversion.

```text
lib/
  app/                 # app bootstrap, routing, app-level composition
  core/                # shared primitives, errors, logging, utilities
  design_system/       # Material tokens, themes, reusable Material widgets
  features/
    dashboard/
      presentation/
      application/
      domain/
      data/
    documents/
    reader/
    editor/
    extraction/
    scanner/
    assistant/
    translator/
    settings/
  platform/             # platform channel contracts/adapters
```

Shared packages may be extracted under `packages/` only when justified by reuse and independent testing.

## Current implementation status

- `lib/design_system/` is populated with centralized Material 3 tokens and `NexorTheme` (THEME-001): color seed/schemes, spacing, radii, motion, typography, and component themes.
- `lib/app/` contains the app root `NexorApp` (`app.dart`) and the adaptive Material 3 shell (APP-001, APP-002): `shell/app_shell.dart` (`AppShell`, `AppDestination`; `NavigationBar` below 600px, `NavigationRail` at 600px and wider), `shell/home_page.dart`, and `shell/placeholder_page.dart`.
- `lib/main.dart` is a thin bootstrap that calls `runApp(const NexorApp())`.
- `lib/core/` contains the pure-Dart storage and file-access contract baseline (STORAGE-001): `core/storage/` (`FileStore`, `KeyValueStore`, `StoragePath`), typed `core/errors/storage_exceptions.dart`, and in-memory test doubles under `core/storage/testing/`.
- `lib/features/settings/` contains the first feature module slice (SETTINGS-001): pure-Dart domain model (`AppSettings`, `AppThemeMode`), repository contract and typed errors under `domain/`, and the schema-versioned JSON repository implementation over `KeyValueStore` under `data/`. No settings UI or application layer exists yet.
- `lib/platform` remains an empty skeleton directory tracked with `.gitkeep`.
- Android platform scaffolding exists under `android/` and is configured to target Android.
- No document-domain feature modules, engine contracts, concrete persistent adapters, settings UI, or third-party runtime dependencies exist yet.

### Remaining foundation-level gaps (not yet implemented)

These must be addressed by later explicitly authorized tasks, not assumed done:

1. Navigation is in-shell `StatefulWidget` index state with `IndexedStack` (compact `NavigationBar` / expanded `NavigationRail`); no router, deep-linking, or per-destination navigation stacks exist yet.
2. State management, dependency injection/composition root, and error reporting conventions are not yet chosen or adopted.
3. No canonical document model, schema versioning, or migration layer exists yet.
4. Storage and file-access interfaces exist (STORAGE-001) and settings persistence is implemented over `KeyValueStore` (SETTINGS-001), but there is no concrete persistent database/file-access adapter yet, and no secure-storage, background-task, or AI-provider contracts exist yet.
5. Only the settings feature has domain/data slices (`lib/features/settings/`); application and presentation layers, settings UI, and all other feature modules do not exist yet. Each feature should establish `presentation/`, `application/`, `domain/`, and `data/` only as needed.
6. Native Kotlin integration should be mediated through stable Dart contracts under `lib/platform/` when the first justified platform feature is authorized.
7. Custom Rich Text Editor, extraction/OCR, scanner, translator, and AI capabilities are intentionally unimplemented; the planned layer boundaries above are compatible with them, but no architecture is proven by code yet.

## Layer responsibilities

- Presentation: Flutter widgets, view models/providers, navigation.
- Application: use cases and orchestration.
- Domain: entities, value objects, business rules, repository/engine contracts.
- Data: local persistence, file adapters, provider adapters, repository implementations.
- Platform: Kotlin/Android integration behind stable Dart contracts.

## Canonical document model

The reader, editor, extraction, and export pipelines must converge on a versioned canonical document model. The model should represent document metadata, pages/sections, text runs, paragraphs, tables/cells, images/figures, equations, styles, layout geometry, links, annotations, and source provenance.

Use schema versioning and migrations. Preserve original source files separately. Keep extraction confidence and source coordinates where available.

## Engine boundaries

Define interfaces for import adapters, renderers, extraction engines, OCR engines, editor commands, export adapters, TTS engines, AI providers, and background task execution. Avoid tying domain entities to a specific third-party package.

## Local-first persistence

Use local database and app-managed files initially. Define interfaces so a future remote implementation could be added, but do not add cloud SDKs or sync now. Secure API credentials using platform-backed secure storage; never store secrets in ordinary app tables or logs.

### Storage contract baseline (STORAGE-001)

- `lib/core/storage/key_value_store.dart`: asynchronous string key/value contract for settings and small metadata (JSON/typed encoding is the caller's responsibility). Secrets are explicitly out of scope for this store.
- `lib/core/storage/file_store.dart`: app-managed binary storage with chunked `Stream<List<int>>` reads/writes, existence checks, deletion, immediate-child listing, and `readBytes`/`writeBytes` convenience extensions. Implementations create missing parents, replace existing files, and preserve previous content when a write stream fails.
- `lib/core/storage/storage_path.dart`: validated relative forward-slash `StoragePath` value object rejecting absolute paths, traversal, backslashes, and empty/NUL segments.
- `lib/core/errors/storage_exceptions.dart`: typed `StorageException` hierarchy (`InvalidStoragePathException`, `StorageNotFoundException`).
- `lib/core/storage/testing/`: `InMemoryFileStore` and `InMemoryKeyValueStore` test doubles. No third-party database, preferences, or file-access package has been adopted yet.

### Settings persistence baseline (SETTINGS-001)

- `lib/features/settings/domain/app_settings.dart`: pure-Dart immutable `AppSettings` value object with `AppThemeMode` (`system`, `light`, `dark`), defaults (`themeMode: system`, `dynamicColorEnabled: false`, `hapticsEnabled: true`, `animationsEnabled: true`), `copyWith`, and value equality.
- `lib/features/settings/domain/settings_repository.dart`: `SettingsRepository` contract (`load`, `save`). Typed failures live in `domain/settings_exceptions.dart` (`InvalidSettingsException`, `UnsupportedSettingsSchemaException`).
- `lib/features/settings/data/key_value_settings_repository.dart`: stores one schema-versioned JSON object (current version `1`) under key `app.settings` in a `KeyValueStore`. Missing key returns defaults; missing fields in a supported schema fall back to defaults; malformed JSON, wrong field types, or unsupported schema versions throw typed errors instead of being silently overwritten. Secrets remain out of scope for this store.

## Background execution

Persist task ID, type, input references, status, progress, checkpoint, retry metadata, and timestamps. Use bounded concurrency, chunking, cancellation, and memory-aware scheduling. UI must remain responsive. Recovery must reconcile persisted task state with Android's actual execution state.
