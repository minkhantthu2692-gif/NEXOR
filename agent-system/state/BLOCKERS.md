## Open blockers

- No Android device visual/touch validation was performed for `TRANSLATOR-001` (Translator destination, language/prompt bottom sheets, keyboard/input limit, accessibility, Copy/Retry actions) or `THEME-003` (Custom color switch, palette reveal/collapse, palette rows, selection highlight, theme application). Coverage is unit/widget tests only.
- No live provider network request was run for the Translator BYOK engine; Gemini/OpenRouter/Groq/OpenAI-compatible request URLs/bodies and response/error mapping are validated with injected fake transport only. Real provider behavior, model availability, and translation quality/rate limits are unverified on-device.
- A pre-existing uncommitted change in `lib/platform/theme/android_dynamic_color_source.dart` and `test/platform/theme/android_dynamic_color_source_test.dart` normalizes signed 32-bit Android ARGB values; it was present before `THEME-003`/`TRANSLATOR-001` and is not part of either authorized scope. It passes tests and is left intact.

## Deferred / not authorized

- User authorization is required before committing, pushing, or proceeding to any new task. Both `THEME-003` and `TRANSLATOR-001` are complete locally but uncommitted and unpushed.
- Translator follow-ups remain unimplemented: local/on-device engines, translating document content from the viewer or automatic document translation, streaming/cancel, history search/clear/delete/export, separate detected-language display, encrypted history, and assistant/editing AI execution.
- Translation history (`app.translator.history`) and custom prompts (`app.translator.prompts`) are unencrypted app-private JSON and may be included in Android auto-backup.
- Prior deferred items remain: AI assistant execution, import/export UI, database adapter, SAF import/export, backup/restore, background tasks, full rich-text editor features, and transactional rollback for AI secret deletion paths.
