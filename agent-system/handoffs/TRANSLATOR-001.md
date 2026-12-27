# Handoff — TRANSLATOR-001

- Status: implementation, tests, documentation, state updates, and handoff completed and pushed in commit `1dc26c6` (with `THEME-003` and the Android dynamic-color signed-ARGB normalization change). Follow-up change (Translator entry point moved from shell navigation to a Home quick action) is committed and pushed in `8c58d07`.
- Agent/tool: Buffy (Freebuff)
- Date: 2026-12-27

## Scope

User asked to read the translator document and implement the Translator feature as described in the project markdown documents. No translator markdown file existed under `docs/features/`; the user chose `docs/PRODUCT_REQUIREMENTS.md` "Translator requirements" as the specification. Recorded as `TRANSLATOR-001` covering the full Translator requirements section: Auto Detect/manual source selection, manual target selection, searchable language picker with recent/frequent languages, local translation history, retry/copy actions, categorized built-in prompt styles plus custom prompts, default 6,000-character input limit configurable in Settings and enforced before sending, and provider/quality disclosure.

## Summary

- Added pure-Dart translator domain under `lib/features/translator/domain/`: `TranslatorLanguage`/`TranslatorLanguages` (Auto Detect plus 44 common languages, search by name/native/code), `TranslationPromptStyle`/`TranslationPromptCategory` (14 built-in styles in 6 purpose categories), `CustomTranslationPrompt`, `TranslationHistoryEntry`, `TranslationEngine` contracts/typed errors, repository contracts, and typed `TranslatorException`s.
- Added schema-v1 strict JSON repositories under `lib/features/translator/data/`: `app.translator.history` (`KeyValueTranslationHistoryRepository`) and `app.translator.prompts` (`KeyValueCustomTranslationPromptRepository`) over `KeyValueStore`; unknown fields, wrong types, non-UTC timestamps, and unsupported schema versions are rejected.
- Added `ByokTranslationEngine` (`lib/features/translator/data/byok_translation_engine.dart`): resolves `AiTask.translator` effective model (override else global default) from `AiConfigurationController`, reads the first usable API key from `SecretStore` via new `AiConfigurationController.readProviderApiKey`, and sends explicit user-initiated HTTPS requests through new `AiHttpPostTransport`/`IoAiHttpPostTransport`: Gemini `generateContent` and OpenAI-style `chat/completions` for OpenRouter, Groq, and OpenAI-compatible providers. Maps failures to typed non-secret errors; never logs keys/bodies.
- Added pure-Dart `TranslatorController`: language/prompt selection, swap, input-limit enforcement before engine calls, translate, retry last request, retry history entry with its original request, local history cap 100 with save-warning behavior, custom prompt add/remove/select, recent/frequent languages derived from history.
- Extended `AppSettings` with `translatorInputLimit` (default 6000, bounds 100–50000) persisted in schema-v1 settings JSON; extended `KeyValueSettingsRepository`, `SettingsController.setTranslatorInputLimit`, and `SettingsPage` with a Translator input-limit dialog and keyed controls.
- Added Material 3 `TranslatorPage`, `TranslatorLanguagePicker`, and `TranslatorPromptPicker`: disclosure/setup card with Open AI settings action, source/target selectors with searchable picker (Recent/Frequently used/All languages; Auto Detect for source), live counter/over-limit warning, style picker grouped by category with custom-prompt add/delete, Translate progress, error/retry card, result card with Copy/Retry, and local history cards with Copy/Retry. All colors use theme roles; no hardcoded UI colors.
- Added `/translator` route and `nexor://translator` normalization, `NexorApp` translator controller composition/wiring, and `main.dart` repository composition. `NexorApp` accepts an optional `TranslationEngine` override for tests. (Initially added as a fifth `AppShell` destination; follow-up below moves it to a Home quick action and top-level full-screen route.)
- Added/updated tests (31 new test cases; total 524) across translator domain/data/application/presentation plus settings and app routing/shell coverage.

## Files changed

New by this task:
- `lib/features/translator/domain/translator_exceptions.dart`
- `lib/features/translator/domain/translator_language.dart`
- `lib/features/translator/domain/translation_prompt_style.dart`
- `lib/features/translator/domain/custom_translation_prompt.dart`
- `lib/features/translator/domain/translation_history_entry.dart`
- `lib/features/translator/domain/translation_engine.dart`
- `lib/features/translator/domain/translation_history_repository.dart`
- `lib/features/translator/domain/custom_translation_prompt_repository.dart`
- `lib/features/translator/data/key_value_translation_history_repository.dart`
- `lib/features/translator/data/key_value_custom_translation_prompt_repository.dart`
- `lib/features/translator/data/byok_translation_engine.dart`
- `lib/features/translator/application/translator_controller.dart`
- `lib/features/translator/presentation/translator_page.dart`
- `lib/features/translator/presentation/translator_language_picker.dart`
- `lib/features/translator/presentation/translator_prompt_picker.dart`
- `test/features/translator/domain/translator_language_test.dart`
- `test/features/translator/data/key_value_translation_history_repository_test.dart`
- `test/features/translator/data/key_value_custom_translation_prompt_repository_test.dart`
- `test/features/translator/data/byok_translation_engine_test.dart`
- `test/features/translator/application/translator_controller_test.dart`
- `test/features/translator/presentation/translator_page_test.dart`
- `docs/decisions/ADR-044-translator-feature-and-byok-translation-engine.md`
- `agent-system/handoffs/TRANSLATOR-001.md`

Modified by this task:
- `lib/app/app.dart`, `lib/app/routing/app_routes.dart`, `lib/app/routing/app_router.dart`, `lib/app/shell/app_shell.dart`, `lib/main.dart`
- `lib/features/ai/application/ai_configuration_controller.dart`, `lib/features/ai/data/ai_http_transport.dart`
- `lib/features/settings/domain/app_settings.dart`, `lib/features/settings/data/key_value_settings_repository.dart`, `lib/features/settings/application/settings_controller.dart`, `lib/features/settings/presentation/settings_page.dart`
- `test/widget_test.dart`, `test/app/app_document_library_test.dart`, `test/app/app_routing_test.dart`, `test/app/app_shell_test.dart`, `test/design_system/nexor_theme_test.dart`
- `test/features/settings/domain/app_settings_test.dart`, `test/features/settings/data/key_value_settings_repository_test.dart`, `test/features/settings/application/settings_controller_test.dart`, `test/features/settings/presentation/settings_page_test.dart`
- `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `docs/PRODUCT_REQUIREMENTS.md`, `docs/TECH_STACK.md`, `README.md`, `quick-start-prompt.md`
- `agent-system/state/PROJECT_STATE.md`, `CURRENT_PHASE.md`, `CURRENT_TASK.md`, `ACTIVE_TASKS.md`, `BLOCKERS.md`, `NEXT_ACTIONS.md`

Not changed by this task:
- Uncommitted `THEME-003` work (pre-existing local changes plus ADR-043/handoff) remains in the working tree.
- Pre-existing uncommitted signed-32-bit ARGB normalization change in `lib/platform/theme/android_dynamic_color_source.dart` and its test remains untouched.

## Decisions

- Kept translator domain/application pure Dart; provider HTTP exists only behind `TranslationEngine` and injected POST transport so tests do not use network.
- Kept API keys exclusively in `SecretStore`; added only a narrow `readProviderApiKey` accessor for provider-backed execution.
- Used existing AI task model routing (`AiTask.translator`) and provider endpoints; no hardcoded model catalog and no new packages.
- Stored history/custom prompts as strict schema-v1 JSON in app-private `KeyValueStore`; settings stay schema v1 with defaulted `translatorInputLimit` and range validation.
- Derived recent/frequent languages from stored history instead of adding another persisted schema.
- Initially added a fifth primary shell destination Translator; follow-up moved it to a Home quick action with a top-level `/translator` route and kept `nexor://translator` normalization.
- Followed AGENTS one-task boundary: no commit/push, no unrelated refactoring, existing theme/document/AI behavior preserved.

## Validation actually run

- `dart format lib test` then `dart format --output=none --set-exit-if-changed .`: passed (151 files, 0 changed).
- `flutter analyze`: passed (`No issues found!`).
- Focused translator widget tests: `flutter test test/features/translator/presentation/translator_page_test.dart -r expanded` passed (4 tests).
- Focused translator/settings/app tests: passed.
- `flutter test -r compact`: passed (524 tests; 31 new).
- `flutter build apk --debug --target-platform android-arm64`: passed (`build/app/outputs/flutter-apk/app-debug.apk`; build log recorded `√ Built build\app\outputs\flutter-apk\app-debug.apk`). No on-device install/run for this task.
- No real external provider requests were executed; HTTP/provider behavior was validated with injected fake transport in unit tests.

## Known limitations / blockers

- No on-device visual/touch/keyboard/accessibility verification of the Translator destination, language/prompt bottom sheets, or Settings limit dialog was performed.
- No live provider network call was tested against Gemini/OpenRouter/Groq/OpenAI-compatible services; request URLs/bodies/response/error mapping were tested with fakes only.
- Only user-entered evidence text is translated; translating document content from the viewer, automatic translation, streaming/cancel, history clear/search/delete/export, separate detected-language display, local AI engines, and assistant/editing execution remain unimplemented.
- History and custom prompts are unencrypted app-private local JSON and may be included in Android auto-backup; users should not store secrets in translated text or prompts.
- Existing uncommitted THEME-003 and the pre-existing AndroidDynamicColorSource normalization change remain in the working tree; no commit/push performed.

## Documentation and state updated

- Added ADR-044.
- Updated `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/SECURITY.md`, `docs/PRODUCT_REQUIREMENTS.md`, `docs/TECH_STACK.md`, `README.md`, `quick-start-prompt.md`, and all `agent-system/state/*` files.

## Remaining work within this task

- None for implementation/documentation. Commit/push and on-device verification require explicit user instruction.

## Suggested next task (not authorized)

- Review and commit/push the uncommitted local work (`TRANSLATOR-001`, `THEME-003`, and the pre-existing dynamic color adapter change) if the user authorizes it, then validate the Translator flow on an Android device with a real configured provider. Await user instruction.

## Follow-up (2026-12-27): Translator entry point

- User requested: put the Translator button on the Home tab as a quick action button, not in the bottom/navigation destinations.
- Removed the `AppDestination.translator` shell destination; `AppDestination` is again Home, Projects, Scanner, Settings.
- `/translator` is now a top-level full-screen route above the shell with its own app bar: back button when pushed, "Go to Home" on a cold deep link.
- `DocumentLibraryPage` accepts `onOpenTranslator` and shows a Material 3 `FilledButton.tonalIcon` Translator quick action (`translatorButtonKey`) above the library content; `app_router.dart` wires it to `context.push(AppRoutes.translator)`.
- `nexor://translator` and `/translator` normalization are unchanged.
- Tests updated/added in `test/app/app_shell_test.dart` and `test/app/app_routing_test.dart`: navigation has no Translator destination; the Home quick action opens Translator outside the shell and Back returns Home; a deep-linked Translator shows "Go to Home" and returns Home.
- Validation: `dart format --output=none --set-exit-if-changed .` passed; `flutter analyze` passed (`No issues found!`); focused app shell/routing tests passed (16); document library app/page tests passed (88); `flutter test -r compact` passed (526 tests). No APK rebuild or on-device visual/touch check for this follow-up.
- Updated ADR-044, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/TECH_STACK.md`, `README.md`, `quick-start-prompt.md`, and `agent-system/state/*`.
- Follow-up commit status: committed and pushed in `8c58d07` (`feat: move Translator to Home quick action (TRANSLATOR-001 follow-up)`). Debug APK rebuilt with `flutter build apk --debug --target-platform android-arm64`, installed on device `9d95m7vg7xydnnib` with `adb install -r -t` (first attempt without `-t` failed with `INSTALL_FAILED_USER_RESTRICTED`), and launched (`MainActivity` resumed). No on-device visual/touch check was done.

**Required final state: STOPPED — waiting for user instruction.**
