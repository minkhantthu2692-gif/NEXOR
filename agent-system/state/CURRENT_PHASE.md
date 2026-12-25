# Current Phase

Phase 0 — Repository and Flutter foundation: complete (`FOUNDATION-001`, `FOUNDATION-002`).
Phase 1 — App shell, design tokens, Material theme foundation, app routing: complete (`THEME-001`, `APP-001`, `APP-002`, `APP-003`).
Phase 2 — Local storage, file access, settings persistence, backup foundations: in progress (`STORAGE-001`, `SETTINGS-001`, `STORAGE-002`, `SETTINGS-002`, `STORAGE-003`).
Phase 3 — Canonical document model and import/export contracts: in progress (`DOCUMENT-001`, `DOCUMENT-002`, `DOCUMENT-003`, `DOCUMENT-004`, `DOCUMENT-005`).
Phase 4 — Reader and document navigation: complete (`DOCUMENT-006`, `DOCUMENT-007`, `DOCUMENT-008`, `DOCUMENT-009`, `DOCUMENT-010`, `DOCUMENT-011`, `DOCUMENT-012`, `DOCUMENT-013`, `DOCUMENT-014`, `DOCUMENT-015`, `DOCUMENT-016`, `DOCUMENT-017`).

Status: `APP-003` (app routing and deep links; ADR-031) delivered `go_router ^14.8.1` integration with `MaterialApp.router`, `StatefulShellRoute.indexedStack` for `/home`, `/projects`, `/scanner`, and `/settings` branches, root-navigator child route `/home/documents/:documentId` for the viewer, `AppRoutes` location/deep-link normalization (`nexor://` custom scheme), Material 3 error recovery screen, and Android `nexor` scheme intent filter with `flutter_deeplinking_enabled=true`. 259 total tests pass. Implementation and docs are complete in the local working tree over baseline `82940cf` (`origin/main`).
