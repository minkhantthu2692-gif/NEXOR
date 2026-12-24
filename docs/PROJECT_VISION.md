# Project Vision

## Product

NEXOR is an Android-first, offline-first document productivity workspace. It combines document reading, structured extraction, document reconstruction/editing, scanning, translation, optional AI assistance, and export.

## Core promises

1. Users retain control of their files and data.
2. Core functionality does not depend on AI or internet access.
3. AI is an optional BYOK capability, not a requirement for normal use.
4. Imported originals are preserved; edits happen in managed working copies.
5. The editor operates on a versioned canonical document model.
6. UI uses Google Material 3 / Material Expressive only.
7. The project can be continued by different coding agents using repository state, not chat history.

## Initial platform and storage

- Android application, Flutter/Dart UI and application logic.
- Kotlin platform integration where Android APIs or performance require it.
- Local-only persistence and file storage in the initial product.
- Future cloud support may be considered through storage/sync abstractions, but Firebase/Supabase are not part of the initial implementation.

## Product quality goals

- Resilient on low-memory Android devices.
- Recoverable long-running work with checkpoints.
- Honest format compatibility and extraction confidence.
- Accessible, responsive, uncluttered Material UI.
- Testable modular engines and import/export adapters.
