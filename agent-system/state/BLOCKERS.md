## Open blockers

- No Android device visual/touch validation was performed for `TRANSLATOR-001` (language/prompt bottom sheets, keyboard/input limit, accessibility, Copy/Retry actions), `THEME-003` (Custom color switch, palette reveal/collapse, palette rows, selection highlight, theme application), or the Home Translator quick action and full-screen Translator app bar. Coverage is unit/widget tests only.
- No live provider network request was run for the Translator BYOK engine; Gemini/OpenRouter/Groq/OpenAI-compatible request URLs/bodies and response/error mapping are validated with injected fake transport only. Real provider behavior, model availability, and translation quality/rate limits are unverified on-device.
- The Translator Home quick-action follow-up is complete locally but uncommitted/unpushed; the debug APK was not rebuilt for it.

## Deferred / not authorized

- User authorization is required before committing/pushing the Translator Home quick-action follow-up or proceeding to any new task.
- Translator follow-ups remain unimplemented: local/on-device engines, translating document content from the viewer or automatic document translation, streaming/cancel, history search/clear/delete/export, separate detected-language display, encrypted history, and assistant/editing AI execution.
- Translation history (`app.translator.history`) and custom prompts (`app.translator.prompts`) are unencrypted app-private JSON and may be included in Android auto-backup.
- Prior deferred items remain: AI assistant execution, import/export UI, database adapter, SAF import/export, backup/restore, background tasks, full rich-text editor features, and transactional rollback for AI secret deletion paths.
