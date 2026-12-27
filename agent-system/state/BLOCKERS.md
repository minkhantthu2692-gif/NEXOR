## Open blockers

- No Android device/emulator is attached (`adb devices -l` was empty). On-device viewer rendering and touch behavior of notes, the notes overview, highlight toggle, match-highlight action, range styling, the DOCUMENT-024 text-selection toolbar, and EDITOR-005 add/delete/save and keyboard behavior were not executed. For AI-001, Android Keystore AES-GCM encryption/decryption through `SecureStorageBridge`, method-channel behavior, and real Settings UI interaction were not executed on-device. For AI-002, on-device visual layout, touch, keyboard, accessibility, and light/dark theme behavior of the polished AI settings section were not executed; coverage is widget tests including a 390×900 dark-theme render test.
- Live provider model discovery was exercised only through unit tests with an injected fake HTTP transport; real Gemini/OpenRouter/Groq/OpenAI-compatible calls require user-supplied API keys and network access and were not executed. No API keys or secrets were used in tests.
- Remote CI run status for commits through `8a6003f` has not been verified in this environment. GitHub metadata requests were blocked by connection resets; only local git state and `git ls-remote` were available.

## Deferred / not authorized

- User authorization is required before committing, pushing, or proceeding to any new task.
- `EDITOR-005` implementation, tests, ADR-040, docs, state, and handoff are complete locally but uncommitted and unpushed; committing/pushing requires fresh explicit authorization.
- `AI-001` implementation, tests, ADR-041, docs, state, and handoff are complete locally but uncommitted and unpushed; committing/pushing requires fresh explicit authorization.
- `AI-002` presentation-only AI settings UI polish, tests, docs, state, and handoff are complete locally but uncommitted and unpushed; committing/pushing requires fresh explicit authorization.
- No on-device validation of editor save/load, alignment rendering, paragraph text editing, paragraph add/delete, or free text-selection gestures was performed (no emulator attached).
- AI request execution (assistant, translator, AI-assisted editing, image generation), sending document content to providers, local AI engines, model parameter/usage history, and backup/restore of keys remain unimplemented and unauthorized.
- Selecting across multiple paragraphs or blocks and adding custom selection handles/menu actions remain unimplemented and unauthorized.
- Deleting a paragraph does not garbage-collect separately stored notes or highlights keyed to its ID; cleanup is deferred and unauthorized.
- Splitting, merging, or reordering paragraphs and adding/removing sections or pages remain unimplemented and unauthorized.
- `removeProvider`/`removeKey` delete secrets before saving updated non-secret config; if config save fails after deletion, a secret can be removed without the metadata update. `addKey` rolls back new secrets on config save failure. `resetToDefaults` similarly deletes secrets before saving the empty config; transactional rollback for deletions/reset is deferred and unauthorized.
