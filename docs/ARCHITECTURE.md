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
- `lib/app/` contains the app root `NexorApp` (`app.dart`) and the minimal Material 3 shell (APP-001): `shell/app_shell.dart` (`AppShell`, `AppDestination`), `shell/home_page.dart`, and `shell/placeholder_page.dart`.
- `lib/main.dart` is a thin bootstrap that calls `runApp(const NexorApp())`.
- `lib/core`, `lib/features`, and `lib/platform` remain empty skeleton directories tracked with `.gitkeep`.
- Android platform scaffolding exists under `android/` and is configured to target Android.
- No feature modules, domain entities, engine contracts, persistence adapters, or third-party runtime dependencies exist yet.

### Remaining foundation-level gaps (not yet implemented)

These must be addressed by later explicitly authorized tasks, not assumed done:

1. Navigation is in-shell `StatefulWidget` index state with `IndexedStack`; no router, adaptive navigation layout, or deep-linking exists yet.
2. State management, dependency injection/composition root, and error reporting conventions are not yet chosen or adopted.
3. No canonical document model, schema versioning, or migration layer exists yet.
4. No storage, file-access, secure-storage, background-task, or AI-provider contracts exist yet.
5. No feature module directory layout exists beyond the empty `lib/features/` root; each feature should establish `presentation/`, `application/`, `domain/`, and `data/` only as needed.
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

## Background execution

Persist task ID, type, input references, status, progress, checkpoint, retry metadata, and timestamps. Use bounded concurrency, chunking, cancellation, and memory-aware scheduling. UI must remain responsive. Recovery must reconcile persisted task state with Android's actual execution state.
