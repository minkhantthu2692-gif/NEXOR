# Handoff — DOCUMENT-001

- Status: completed (uncommitted)
- Agent/tool: OpenCode (deepseek-v4.1-flash-free)
- Date: 2026-12-24

## Summary

Defined the versioned canonical document model v1 core in pure Dart and implemented a strict schema-versioned JSON codec with unit tests. No UI, import/export engine, repository, persistence wiring, or dependency was added.

Added:

- `lib/features/documents/domain/document_exceptions.dart` — sealed `DocumentException` with `InvalidDocumentException(reason)` and `UnsupportedDocumentSchemaException(foundVersion, supportedVersion)`.
- `lib/features/documents/domain/document_validation.dart` — shared non-blank and UTC timestamp validation helpers used by domain constructors.
- `lib/features/documents/domain/document_equality.dart` — dependency-free `documentListEquals` / `documentListHash` helpers for deep collection equality and hash codes.
- `lib/features/documents/domain/text_run.dart` — immutable `TextRun` with non-empty `text` (whitespace-only text allowed), value equality/hash.
- `lib/features/documents/domain/document_metadata.dart` — `DocumentMetadata` with non-blank `title`, non-blank `authors` (unmodifiable copy), UTC `createdAt`/`updatedAt`, `updatedAt >= createdAt`, `copyWith`, value equality/hash.
- `lib/features/documents/domain/document_provenance.dart` — `DocumentSourceType` (`created`, `imported`, `scanned`, `derived`) and `DocumentProvenance`: `created` forbids `sourceFileName`/`importedAt`; non-`created` requires UTC `importedAt`; optional `sourceFileName` rejects blank, `.`/`..`, `/`, `\`, and NUL.
- `lib/features/documents/domain/document_page.dart` — `DocumentPage` with non-blank `id` and optional non-blank `label`.
- `lib/features/documents/domain/document_block.dart` — sealed `DocumentBlock` with non-blank `id`; `ParagraphBlock` with unmodifiable `runs` (empty allowed) and optional non-blank `pageId`.
- `lib/features/documents/domain/document_section.dart` — `DocumentSection` with non-blank `id`, optional non-blank `title`, and unmodifiable `blocks`.
- `lib/features/documents/domain/document.dart` — `Document` with non-blank `id`, metadata, provenance, unmodifiable `pages`/`sections`, non-empty `sections`, unique page/section/block IDs, block IDs unique document-wide, paragraph `pageId` references validated against declared pages, `copyWith`, deep equality/hash.
- `lib/features/documents/data/document_json_codec.dart` — `DocumentJsonCodec` (`currentSchemaVersion == 1`) with `toJson`, `encode`, and `decode`:
  - v1 shape: top-level `schemaVersion`, `id`, `metadata` (`title`, `authors`, `createdAt`, `updatedAt`), `provenance` (`sourceType`, optional `sourceFileName`, optional `importedAt`), `pages` (`id`, optional `label`), `sections` (`id`, optional `title`, `blocks`), paragraph blocks (`type: "paragraph"`, `id`, optional `pageId`, `runs`), runs (`text`).
  - encoder omits absent optional fields and emits explicit schema strings for source/block types; top-level fields, `authors`, `pages`, `sections`, `blocks`, and `runs` are always present.
  - decoder accepts absent or explicit-null optional fields, requires all other fields/arrays, rejects unknown fields at every object level with contextual `InvalidDocumentException`s, rejects unsupported source/block types, validates ISO-8601 UTC timestamps (offsets normalized to UTC; zone-less rejected), and propagates domain invariant failures as `InvalidDocumentException`.
  - non-integer/missing `schemaVersion` is invalid; unsupported versions throw `UnsupportedDocumentSchemaException` before v1 field validation so future-schema payloads are not misreported as unknown-field errors.
- Tests:
  - `test/features/documents/domain/document_model_test.dart` — 33 tests covering validation, immutability/input-copy behavior, `copyWith`, value equality/hash, duplicate IDs, and page-reference invariants.
  - `test/features/documents/data/document_json_codec_test.dart` — 26 tests covering exact v1 shape/optional omission, created-document minimal shape, all provenance source names, round-trips (unicode, whitespace, empty runs, explicit nulls, UTC offset normalization), malformed/non-object payloads, schema-version handling, unknown fields at every level, wrong/missing types, timestamp validation, and propagation of domain invariants.
- `docs/decisions/ADR-014-canonical-document-model.md`.

## Files changed

- Added: `lib/features/documents/domain/document_exceptions.dart`, `lib/features/documents/domain/document_validation.dart`, `lib/features/documents/domain/document_equality.dart`, `lib/features/documents/domain/text_run.dart`, `lib/features/documents/domain/document_metadata.dart`, `lib/features/documents/domain/document_provenance.dart`, `lib/features/documents/domain/document_page.dart`, `lib/features/documents/domain/document_block.dart`, `lib/features/documents/domain/document_section.dart`, `lib/features/documents/domain/document.dart`, `lib/features/documents/data/document_json_codec.dart`, `test/features/documents/domain/document_model_test.dart`, `test/features/documents/data/document_json_codec_test.dart`, `docs/decisions/ADR-014-canonical-document-model.md`, `agent-system/handoffs/DOCUMENT-001.md`
- Modified: `docs/ARCHITECTURE.md`, `docs/TECH_STACK.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `README.md`, `agent-system/state/PROJECT_STATE.md`, `CURRENT_PHASE.md`, `CURRENT_TASK.md`, `ACTIVE_TASKS.md`, `BLOCKERS.md`, `NEXT_ACTIONS.md`
- Dependencies: none added/changed.

## Decisions

- ADR-014: canonical document model v1 core + strict JSON codec in pure Dart, schema version `1`, no Flutter/platform/storage imports, no package additions.
- Domain constructors enforce invariants; collections are stored as unmodifiable copies; validation rejects non-blank violations without mutating/trimming stored values (whitespace-only `TextRun` text is intentionally allowed).
- Page/section/block IDs are non-blank; block IDs are unique across the document; every paragraph `pageId` must reference a declared page; at least one section is required; empty pages/runs are allowed.
- `DocumentProvenance` distinguishes `created` from imported/scanned/derived: created documents carry no source filename/imported timestamp; the other sources require a UTC `importedAt`.
- Codec encoding is deterministic: absent optionals are omitted, explicit switches map source/block types to stable schema strings, timestamps are encoded as UTC ISO-8601.
- Strict decoding treats unknown fields, missing required fields, wrong types, malformed JSON, and unsupported types as typed errors. Schema version is checked before v1 field validation so a future payload surfaces `UnsupportedDocumentSchemaException`.
- Shared `documentListEquals`/`documentListHash` helpers avoid adding a collection package; no persistence/repository/UI design is implied by this task.

## Validation actually run

| Command | Result |
|---|---|
| `dart format .` | Passed; final pass 0 changed (53 files) |
| `dart format --output=none --set-exit-if-changed .` | Passed (53 files, 0 changed) |
| `flutter analyze` | Passed: No issues found |
| `flutter test test/features/documents -r expanded` | Passed: 58 tests in the intermediate run; the final source-type encoding test was added afterward and validated in the full run below |
| `flutter test -r expanded` | Passed: 143 tests (84 existing + 59 new: 33 domain + 26 codec) |
| `flutter build apk --debug` | Not run in DOCUMENT-001; no Android/platform/runtime files changed |

Issues fixed during validation: two `require_trailing_commas` lints in tests; provenance encoding was changed from enum `.name` to an explicit switch with a new test covering all four source names; simplified one test fixture construction. No test failures occurred in the final runs.

Not run: Android device/emulator build or runtime behavior; no platform code changed.

## Known limitations / blockers

- v1 supports only paragraph blocks and text runs. Tables/cells, images/figures, equations, styles, layout geometry, links, annotations, extraction confidence, and source coordinates are not implemented.
- No schema migration layer exists; changing v1 incompatibly requires a version bump/migration decision. Decoding rejects unknown fields and block types intentionally.
- `DocumentJsonCodec` handles complete JSON strings and `Document` construction materializes the whole document in memory; no payload-size limit, decompression protection, or streaming path exists yet. Performance on large documents is unmeasured.
- No document repository/persistence contract, UI, import/export engine, or app/storage wiring exists; neither domain nor codec is consumed by runtime code yet.
- Timestamps must be UTC; UTC-offset strings are normalized, zone-less timestamps are rejected.
- DOCUMENT-001 changes remain uncommitted/unpushed; commit/push requires separate authorization.
- Recommended next step `DOCUMENT-002` (persistence) is a suggestion only and awaits separate authorization.
- Existing environment issues remain: Git pushes need HTTP/1.1; GitHub API requests timed out earlier; no Android device/emulator connected; prior STORAGE-003 `flutter build apk --debug` failed on a Maven Central read timeout in Flutter's Gradle plugin build and no APK was produced.

## Documentation and state updated

- `docs/ARCHITECTURE.md`: current implementation status, remaining gaps, documents feature slice note, and new "Document model v1 core (DOCUMENT-001; ADR-014)" section with schema shape and deferred items.
- `docs/TECH_STACK.md`: document model baseline bullet, document-model table row, and dependency wording corrected to include admitted preferences and path plugins.
- `docs/ROADMAP.md`: Phase 3 status includes DOCUMENT-001 delivered and remaining gaps.
- `docs/SECURITY.md`: noted strict JSON validation and current absence of payload-size/decompression/streaming limits.
- `README.md`: maturity paragraph includes canonical document model core + codec and remaining gaps.
- `docs/decisions/ADR-014-canonical-document-model.md`: accepted decision, schema, strictness rules, non-goals, consequences, validation notes.
- `agent-system/state/PROJECT_STATE.md`, `CURRENT_PHASE.md`, `CURRENT_TASK.md`, `ACTIVE_TASKS.md`, `BLOCKERS.md`, `NEXT_ACTIONS.md`: updated for DOCUMENT-001 completion, current uncommitted state, and remaining limitations.
- `agent-system/handoffs/DOCUMENT-001.md` (this file).

## Remaining work within this task

None in code scope. Commit/push and runtime adoption await separate authorization.

## Suggested next task (not authorized)

`DOCUMENT-002` — Persist canonical documents locally: define a document repository contract in pure Dart and implement it over the existing `FileStore` and `DocumentJsonCodec` (create/read/update/delete/list with typed errors and tests); no UI or import/export engines. This would be the first feature consumer of `FileSystemFileStore`. Do not begin it without a separate user instruction.

**Required final state: STOPPED — waiting for user instruction.**
