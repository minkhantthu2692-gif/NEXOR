# Current Phase

Phase 0 — Repository and Flutter foundation: complete (`FOUNDATION-001`, `FOUNDATION-002`).
Phase 1 — App shell, design tokens, Material theme foundation, app routing: complete (`THEME-001`, `APP-001`, `APP-002`, `APP-003`).
Phase 2 — Local storage, file access, settings persistence, backup foundations: in progress (`STORAGE-001`, `SETTINGS-001`, `STORAGE-002`, `SETTINGS-002`, `STORAGE-003`).
Phase 3 — Canonical document model and import/export contracts: in progress (`DOCUMENT-001`, `DOCUMENT-002`, `DOCUMENT-003`, `DOCUMENT-004`, `DOCUMENT-005`).
Phase 4 — Reader and document navigation: in progress (`DOCUMENT-006`, `DOCUMENT-007`, `DOCUMENT-008`, `DOCUMENT-009`, `DOCUMENT-010`, `DOCUMENT-011`, `DOCUMENT-012`, `DOCUMENT-013`, `DOCUMENT-014`, `DOCUMENT-015`, `DOCUMENT-016`, `DOCUMENT-017`, `DOCUMENT-018`).

Status: `DOCUMENT-018` (viewer zoom and layout controls; ADR-032) delivered a presentation-only Material 3 app-bar zoom menu (`Zoom in`, `Zoom out`, `Fit width`, `Fit height`) that scales viewer content through `MediaQuery.textScaler` with zoom clamped to 50%–200% in 25-point steps, fit-width reset to the 100% reflow baseline, and fit-height shrink-to-fit (never enlarging, with post-frame overflow checks). 263 total tests pass. Implementation and docs are complete; feature commit `560cbf7` is on `origin/main`.
