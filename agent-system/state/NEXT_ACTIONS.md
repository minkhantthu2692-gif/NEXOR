# Suggested Next Actions (Not Authorized)

No tasks are currently authorized. `SCANNER-001` (Scanner page foundation, ADR-045) is complete locally but uncommitted/unpushed. Latest pushed commit is `24cde08`; latest feature commit is `8c58d07` (Translator Home quick action).

Suggested next tasks (awaiting user authorization):
1. Commit and push SCANNER-001 if the user authorizes it.
2. On-device validation of the Scanner page (Document scan and QR code scan entries, camera-access states), the Home Translator quick action, the full-screen Translator route/back behavior, and Custom color settings.
3. Scanner follow-ups subject to a new authorized task ID/scope: camera-backed `ScannerGateway` with camera permission, document page capture, QR decoding with local result display, OCR/text extraction, or saving scanned documents to the library. A camera/scanner package and Android permission require approval first.
4. Translator follow-ups (translate selected document text from the viewer, streaming/cancel, history management/search/clear, separate detected-language display), AI assistant execution, `STORAGE-004` (document database adapter / SAF import/export), or content-editor follow-ups.

Do not begin any task, commit, or push without explicit user instruction.
