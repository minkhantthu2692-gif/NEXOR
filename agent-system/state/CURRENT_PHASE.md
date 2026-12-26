# Current Phase

Phase 0 — Repository and Flutter foundation: complete (`FOUNDATION-001`, `FOUNDATION-002`).
Phase 1 — App shell, design tokens, Material theme foundation, app routing: complete (`THEME-001`, `APP-001`, `APP-002`, `APP-003`).
Phase 2 — Local storage, file access, settings persistence, backup foundations: in progress (`STORAGE-001`, `SETTINGS-001`, `STORAGE-002`, `SETTINGS-002`, `STORAGE-003`).
Phase 3 — Canonical document model and import/export contracts: in progress (`DOCUMENT-001`, `DOCUMENT-002`, `DOCUMENT-003`, `DOCUMENT-004`, `DOCUMENT-005`).
Phase 4 — Reader and document navigation: in progress (`DOCUMENT-006`, `DOCUMENT-007`, `DOCUMENT-008`, `DOCUMENT-009`, `DOCUMENT-010`, `DOCUMENT-011`, `DOCUMENT-012`, `DOCUMENT-013`, `DOCUMENT-014`, `DOCUMENT-015`, `DOCUMENT-016`, `DOCUMENT-017`, `DOCUMENT-018`, `DOCUMENT-019`, `DOCUMENT-020`).

Status: `DOCUMENT-020` (notes overview in the viewer; ADR-034) delivered a presentation-only Material 3 app-bar notes action (shown only when saved notes match visible paragraphs and disabled while a note write is in flight) and a bottom sheet listing notes in paragraph order with note text, paragraph excerpts, and a note count; selecting a note jumps to its paragraph through the existing anchors. 300 total tests pass (207 documents-related). Implementation, tests, ADR-034, and docs are complete; feature commit `9b7f651` is on `origin/main` (pushed with explicit user authorization together with the state/handoff follow-up commit).
