# ADR-014: Canonical document model v1 core and JSON codec

- Status: Accepted
- Date: 2026-12-24
- Related task: DOCUMENT-001

## Context

The reader, editor, extraction, and export pipelines need a versioned canonical document representation instead of format-specific or UI-specific models. Phase 3 begins with a small, pure-Dart core that can be validated and tested independently before any editor UI, import/export engine, or persistence adapter consumes it. DOCUMENT-001 authorized document identity/metadata, provenance, pages/sections, paragraphs, text runs, schema versioning, JSON serialization/validation, and unit tests, with no UI, import/export, or repository wiring.

## Decision

- Place the model in `lib/features/documents/domain/` and the codec in `lib/features/documents/data/document_json_codec.dart`. Both are pure Dart with no Flutter, Android, storage-adapter, or third-party imports; no package is added.
- Domain objects are immutable value objects/entities with validation in constructors, unmodifiable collection copies, deep value equality/hash codes, and no global state:
  - `Document`: non-blank `id`, `DocumentMetadata`, `DocumentProvenance`, `pages` (default empty), and non-empty `sections`; unique page IDs, unique section IDs, unique block IDs across the whole document, and every paragraph `pageId` must reference a declared page.
  - `DocumentMetadata`: non-blank `title`, non-blank `authors` entries, and UTC `createdAt`/`updatedAt` with `updatedAt` not before `createdAt`.
  - `DocumentProvenance`: `DocumentSourceType.created|imported|scanned|derived`. `created` forbids `sourceFileName` and `importedAt`; non-`created` requires a UTC `importedAt`; optional `sourceFileName` must be non-blank, not `.`/`..`, and contain no `/`, `\`, or NUL.
  - `DocumentPage`: non-blank `id` and optional non-blank `label`.
  - `DocumentSection`: non-blank `id`, optional non-blank `title`, and `blocks`.
  - `DocumentBlock` is sealed; v1 has only `ParagraphBlock` with non-blank `id`, `runs` (possibly empty), and optional non-blank `pageId`.
  - `TextRun`: non-empty `text`; whitespace-only text is preserved and allowed.
- Use typed errors in `domain/document_exceptions.dart`: sealed `DocumentException` with `InvalidDocumentException(reason)` and `UnsupportedDocumentSchemaException(foundVersion, supportedVersion)`.
- Provide `DocumentJsonCodec` with `currentSchemaVersion == 1`, `toJson`, `encode`, and `decode`. The v1 JSON shape is:

```json
{
  "schemaVersion": 1,
  "id": "doc-1",
  "metadata": {
    "title": "Field Notes",
    "authors": ["Ada Lovelace"],
    "createdAt": "2026-12-24T10:30:00.000Z",
    "updatedAt": "2026-12-24T11:45:00.000Z"
  },
  "provenance": {
    "sourceType": "imported",
    "sourceFileName": "field-notes.pdf",
    "importedAt": "2026-12-24T10:29:30.000Z"
  },
  "pages": [{"id": "page-1", "label": "Cover"}],
  "sections": [
    {
      "id": "sec-1",
      "title": "Introduction",
      "blocks": [
        {
          "type": "paragraph",
          "id": "p-1",
          "pageId": "page-1",
          "runs": [{"text": "Hello "}, {"text": "世界"}]
        }
      ]
    }
  ]
}
```

- Encoding omits absent optional fields (`sourceFileName`, `importedAt`, page `label`, section `title`, paragraph `pageId`) and emits explicit schema strings for source and block types. Top-level fields, `metadata.authors`, `pages`, `sections`, section `blocks`, and paragraph `runs` are always present.
- Decoding is strict: malformed JSON, non-object/non-array shapes, missing required fields, wrong types, explicit nulls for required fields, and unknown fields at every object level throw `InvalidDocumentException`. Optional fields may be absent or explicitly null. Unknown `sourceType`/block `type` values are rejected. Domain invariant failures propagate as `InvalidDocumentException`.
- `schemaVersion` must be an integer. A non-integer/missing version is invalid; any version other than `1` throws `UnsupportedDocumentSchemaException`, checked before v1 unknown-field validation so future-schema payloads are reported as unsupported rather than malformed for v1.
- Timestamps use ISO-8601 strings; decoding requires `DateTime.tryParse` to yield a UTC instant, rejects zone-less timestamps, and normalizes offsets to UTC. Encoding emits `.toUtc().toIso8601String()`.
- Non-goals for this task: additional block types (tables/cells, images/figures, equations), styles, layout geometry, links, annotations, extraction confidence/source coordinates, migrations, document repository/persistence, payload-size limits/streaming, editor commands/UI, and import/export engines. Nothing is wired into `NexorApp`, `main.dart`, storage adapters, or the app shell.

## Rationale

A typed immutable model with constructor invariants makes invalid documents hard to construct and keeps all downstream features aligned on one representation. Keeping the core and codec in pure Dart means they can be tested quickly without Flutter or platform plugins, and prevents format/UI/storage concerns from leaking into the domain. Strict decoding avoids silently dropping unknown data and makes schema evolution explicit: payloads with a future schema version surface an unsupported-version error, while adding fields/blocks to v1 later requires a schema-version decision rather than being silently ignored. No collection or serialization package is needed for this small surface.

## Consequences

- Future block types require same-library additions to the sealed `DocumentBlock` hierarchy, codec support, invariant updates, and tests. Because v1 decoding rejects unknown fields/types, incompatible additions require a schema version bump and migration decision.
- The model currently materializes whole in-memory objects and the codec handles complete JSON strings; large-document limits/streaming and database persistence remain future work.
- Future document repositories/adapters can use `DocumentJsonCodec` without changing domain objects, but must add their own storage/lifecycle contracts, typed operation errors, and payload-size policy.
- Extending the model (styles, layout, extraction metadata) should preserve v1 readability or introduce an explicit migration path; `UnsupportedDocumentSchemaException` already provides the typed signal for unsupported versions.
- No runtime dependency, wiring, Android build change, or UI behavior is introduced by DOCUMENT-001.

## Validation notes

- `dart format --output=none --set-exit-if-changed .` passed (53 files, 0 changed).
- `flutter analyze` passed with no issues.
- `flutter test -r expanded` passed: 143 tests (84 existing + 59 new: 33 domain model tests, 26 codec tests).
- Not run: `flutter build apk --debug`, device/emulator tests, or runtime UI behavior (no platform behavior changed in this task; the earlier STORAGE-003 debug build failure on Maven Central remains an environment limitation).
