# Suggested Next Actions (Not Authorized)

No tasks are currently authorized. `SCANNER-002` (Camera permission gateway, ADR-046) is complete and pushed in `0b9c38a`. Latest pushed commit is `0b9c38a`; latest pushed feature commit is `0b9c38a` (`SCANNER-002`).

Suggested next tasks (awaiting user authorization):
1. On-device validation of SCANNER-002 camera permission states (denied → request → denied/permanently denied/Settings → granted) and of the Scanner page, the Home Translator quick action, the full-screen Translator route/back behavior, and Custom color settings. A debug APK was built but no device was attached at build time.
2. Scanner follow-ups subject to a new authorized task ID/scope and package approval: camera preview and document page capture, QR decoding with local result display, OCR/text extraction, or saving scanned documents to the library. Any new camera/scanner package requires explicit approval first.
3. Translator follow-ups (translate selected document text from the viewer, streaming/cancel, history management/search/clear, separate detected-language display), AI assistant execution, `STORAGE-004` (document database adapter / SAF import/export), or content-editor follow-ups.
4. Commit/push is not needed; SCANNER-002 is already pushed.

Do not begin any task, commit, or push without explicit user instruction.
