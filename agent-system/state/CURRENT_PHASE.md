# Current Phase

Phase 0 — Repository and Flutter foundation: complete (`FOUNDATION-001`, `FOUNDATION-002`).
Phase 1 — App shell, design tokens, Material theme foundation, app routing: complete (`THEME-001`, `APP-001`, `APP-002`, `APP-003`).
Phase 2 — Local storage, file access, settings persistence, backup foundations: in progress (`STORAGE-001`, `SETTINGS-001`, `STORAGE-002`, `SETTINGS-002`, `STORAGE-003`).
Phase 3 — Canonical document model and import/export contracts: in progress (`DOCUMENT-001`, `DOCUMENT-002`, `DOCUMENT-003`, `DOCUMENT-004`, `DOCUMENT-005`).
Phase 4 — Reader and document navigation: in progress (`DOCUMENT-006`, `DOCUMENT-007`, `DOCUMENT-008`, `DOCUMENT-009`, `DOCUMENT-010`, `DOCUMENT-011`, `DOCUMENT-012`, `DOCUMENT-013`, `DOCUMENT-014`, `DOCUMENT-015`, `DOCUMENT-016`, `DOCUMENT-017`, `DOCUMENT-018`, `DOCUMENT-019`, `DOCUMENT-020`, `DOCUMENT-021`, `DOCUMENT-022`, `DOCUMENT-023`).

Status: `DOCUMENT-023` (saved text-range highlights in the viewer; ADR-037) extended `DocumentHighlight` with optional `start`/`end` offsets, bumped the highlights payload to `schemaVersion: 2` with version 1 read compatibility, added `DocumentHighlightEditor.toggleRange`/`containsRange`, added a `Highlight match` action to the search panel for the current search match, and rendered saved ranges with `primaryContainer` styling under search-match priority. 353 total tests pass (66 in the page widget suite). Implementation, tests, ADR-037, and docs are complete; feature commit `5c5acd6` is on `origin/main` (pushed with explicit user authorization together with the state/handoff follow-up commit).
