# Suggested Next Actions (Not Authorized)

No tasks are currently authorized. `SCANNER-002` (Camera permission gateway, ADR-046) is complete locally but uncommitted/unpushed. Latest pushed commit is `f88f420`; latest pushed feature commit is `31f85b1` (`SCANNER-001`).

Suggested next tasks (awaiting user authorization):
1. Commit and push SCANNER-002 if the user authorizes it.
2. On-device validation of SCANNER-002 camera permission states (denied → request → denied/permanently denied/Settings → granted) and of the Scanner page, the Home Translator quick action, the full-screen Translator route/back behavior, and Custom color settings. A debug APK was built but no device was attached at build time.
3. Scanner follow-ups subject to a new authorized task ID/scope and package approval: camera preview and document page capture, QR decoding with local result display, OCR/text extraction, or saving scanned documents to the library. Any new camera/scanner package requires explicit approval first.
4. Translator follow-ups (translate selected document text from the viewer, streaming/cancel, history management/search/clear, separate detected-language display), AI assistant execution, `STORAGE-004` (document database adapter / SAF import/export), or content-editor follow-ups.

Do not begin any task, commit, or push without explicit user instruction.
