## Open blockers

- No Android device visual/touch validation was performed for `TRANSLATOR-001` (language/prompt bottom sheets, keyboard/input limit, accessibility, Copy/Retry actions), `THEME-003` (Custom color switch, palette reveal/collapse, palette rows, selection highlight, theme application), or the Home Translator quick action and full-screen Translator app bar. Coverage is unit/widget tests only. The Translator quick-action APK was installed and launched on the device (`MainActivity` resumed), but no screen was viewed or tapped.
- No live provider network request was run for the Translator BYOK engine; Gemini/OpenRouter/Groq/OpenAI-compatible request URLs/bodies and response/error mapping are validated with injected fake transport only. Real provider behavior, model availability, and translation quality/rate limits are unverified on-device.
- `SCANNER-001` and `SCANNER-002` have no on-device visual/touch/accessibility verification. `SCANNER-002` adds only real camera permission states through `permission_handler`; no camera preview, capture, QR decoding, or OCR exists. Permission states are tested with fake sources/gateways only; the runtime permission dialog and denied/permanently-denied transitions were not exercised on a device (no device was attached at build time).
- `SCANNER-002` requires `compileSdk = 37` and `permission_handler ^13.1.1`; Maven Central was unreachable from the local build environment, so the debug APK build used a temporary local Gradle mirror init script (removed after the build, not committed). A clean build environment needs Maven Central or a mirror.

## Deferred / not authorized

- User authorization is required before committing/pushing SCANNER-002 or starting any new task.
- Scanner features remain unimplemented: camera preview, camera hardware detection, document page capture, QR decoding and result display, OCR/text extraction, saving scanned documents into the library, and multi-page scanning. Adding another camera or scanner package requires dependency and permission approval first.
- Translator follow-ups remain unimplemented: local/on-device engines, translating document content from the viewer or automatic document translation, streaming/cancel, history search/clear/delete/export, separate detected-language display, encrypted history, and assistant/editing AI execution.
- Translation history (`app.translator.history`) and custom prompts (`app.translator.prompts`) are unencrypted app-private JSON and may be included in Android auto-backup.
- Prior deferred items remain: AI assistant execution, import/export UI, database adapter, SAF import/export, backup/restore, background tasks, full rich-text editor features, and transactional rollback for AI secret deletion paths.
