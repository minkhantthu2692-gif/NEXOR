# ADR-044: Translator feature and optional BYOK translation engine

- Status: Accepted
- Date: 2026-12-27
- Related task: TRANSLATOR-001
- Related ADRs: ADR-002, ADR-010, ADR-012, ADR-041

## Context

`docs/PRODUCT_REQUIREMENTS.md` requires an optional, AI/provider-backed Translator module with Auto Detect and manual source-language selection, manual target-language selection, a searchable language picker with frequently used and recent languages, local translation history, retry and copy actions, categorized built-in prompt styles plus custom prompts, a default 6,000-character input limit configurable in Settings and enforced before sending, and clear disclosure that language coverage and quality depend on the selected provider/engine.

AI-001/AI-002 delivered optional BYOK provider/key/model configuration and live model discovery, including an optional `translator` task model override, but no AI request execution and no `lib/features/translator/` module existed. No translator markdown specification existed under `docs/features/`; the user chose to use the Translator requirements section of `docs/PRODUCT_REQUIREMENTS.md` as the specification and authorized implementing the feature.

## Decision

- Add a pure-Dart translator feature module under `lib/features/translator/` with domain, data, application, and presentation slices. Domain code has no Flutter, Android, or storage-adapter imports.
- Domain contracts and models:
  - `TranslatorLanguage` plus `TranslatorLanguages`: dependency-free catalog of common languages with `auto` Auto Detect as a source-only option, default source `auto`, default target `en`, case-insensitive search over name/native name/code, and known-code validation.
  - `TranslationPromptStyle` and `TranslationPromptCategory`: 14 built-in styles grouped into General, Business, Academic, Technical, Creative, and Personal categories, default `natural`.
  - `CustomTranslationPrompt`: user-defined label (max 80 characters) and style instruction (max 600 characters) with generated local IDs and UTC timestamps.
  - `TranslationHistoryEntry`: immutable local history record (source/translated text, source/target language codes, prompt label/instruction, engine label, UTC timestamp) with strict validation.
  - `TranslationEngine` / `TranslationEngineRequest` / `TranslationEngineResult` / `TranslationEngineException` with typed, non-secret error kinds (`notConfigured`, `unauthorized`, `network`, `notFound`, `rateLimited`, `server`, `invalidResponse`, `secureStorage`, `unknown`).
  - `TranslationHistoryRepository` and `CustomTranslationPromptRepository` persistence contracts and typed `TranslatorException`s.
- Local persistence: `KeyValueTranslationHistoryRepository` and `KeyValueCustomTranslationPromptRepository` store strict schema-versioned JSON (`schemaVersion: 1`) under `app.translator.history` and `app.translator.prompts` in the existing `KeyValueStore`. They reject malformed payloads, unknown fields, wrong types, non-UTC timestamps, and unsupported schema versions without overwriting stored data. No secrets are stored there.
- Input limit: add `AppSettings.translatorInputLimit` with default `6000` and bounds `100..50000`, persisted in the existing schema-v1 settings JSON (missing field defaults; invalid values throw `InvalidSettingsException`). Add `SettingsController.setTranslatorInputLimit` (rejects out-of-range values without saving) and a Settings "Translator" card with an input-limit dialog. `TranslatorController` enforces Unicode code-point count against the current limit before any engine call and shows a clear error with Retry unavailable when blocked.
- Application state: pure-Dart `TranslatorController` owns source/target selection, built-in/custom prompt selection, translation in progress, current result, error/warning state, local history (capped at 100 newest entries), and custom prompts. It derives recent and frequent languages from local history, supports translation, retry of the last request, retry of any history entry with its original text/languages/prompt, and add/remove/select custom prompts. A history-save failure keeps the visible result and exposes a warning.
- Optional BYOK engine: `ByokTranslationEngine` resolves the effective model for `AiTask.translator` (translator override, else global default) from `AiConfigurationController`, reads the first usable API key only from `SecretStore` through a new controller method `readProviderApiKey`, and sends an explicit user-initiated HTTPS request through a new injectable `AiHttpPostTransport` / `IoAiHttpPostTransport`:
  - Gemini: `POST /v1beta/models/<model>:generateContent` with `x-goog-api-key`, system instruction, user text, and `temperature: 0.2`.
  - OpenRouter, Groq, and OpenAI-compatible providers: `POST .../chat/completions` with Bearer authorization and system/user messages.
  - The system prompt tells the model to detect the source language automatically or use the selected source, translate into the target language, apply the selected style instruction, preserve meaning/line breaks, return only translated text, and treat user text as text only.
  - Provider errors map to typed `TranslationEngineException`s with non-secret messages; API keys, request bodies, and response bodies are never logged or shown.
- UI: add a Material 3 Translator quick action button on Home that pushes the top-level full-screen `AppRoutes.translator` route (`/translator`; `nexor://translator` deep link still normalizes to it). The Translator is not a shell navigation destination. The pushed route has a back button; a cold deep link has a "Go to Home" action. `TranslatorPage` is Material 3 only and uses theme `ColorScheme` roles/tokens (no hardcoded colors):
  - quality/provider disclosure and AI-setup guidance card with an Open AI settings action when no translator model is configured;
  - source/target language selectors with swap action and a searchable modal picker showing Recent, Frequently used, and All languages sections; source includes Auto Detect;
  - text input with live character counter and over-limit messaging;
  - prompt style picker grouped by purpose with custom-prompt creation and deletion;
  - Translate progress state; error card with Retry; result card with Copy and Retry; local history cards with Copy and Retry actions;
  - explicit user action is required to send text; no automatic document-content transmission.
- Wiring: `NexorApp` requires translation history/custom-prompt repositories, accepts an optional `TranslationEngine` override for tests, creates/disposes `TranslatorController`, and passes it through the router to the Translator route. `lib/main.dart` composes the two `KeyValue` repositories. `AppSettings`, `KeyValueSettingsRepository`, `SettingsController`, `SettingsPage`, `AppRoutes`, `AppRouter`, `DocumentLibraryPage` (quick action callback), and AI HTTP transport/controller receive the minimal additions required above. `AppDestination` remains Home, Projects, Scanner, and Settings.
- No new Dart/Flutter/Android packages, permissions, Kotlin channels, or settings schema version bump.

## Rationale

The translator needs provider-hosted translation to satisfy the optional BYOK product model, but the rest of AI execution (assistant, editing, streaming) is not yet authorized. A translator-scoped `TranslationEngine` contract keeps provider transport isolated behind an interface, lets widget/controller tests run without network access, and allows a future local or alternative engine without changing UI/application state. Using the existing AI configuration and secure secret store avoids duplicating provider/key management and respects the rule that API keys never enter `KeyValueStore`. Strict local JSON codecs follow the existing settings/AI/document persistence conventions. Deriving recent/frequent languages from stored history avoids another persisted schema. Keeping the input limit in `AppSettings` makes it configurable in Settings while the controller still enforces it before any request.

## Consequences

- Users with a configured AI provider, key, and model (or translator override) can translate user-entered text, choose languages and prompt styles, manage custom prompts, and browse/retry/copy local history. Without configuration, the page explains what is missing and no network request is made.
- Language coverage and translation quality depend on the selected provider/model; the UI states this. Auto Detect asks the provider/model to detect the source language and does not display a separate detected-language label.
- Translation history and custom prompts are app-private but unencrypted and may be included in Android auto-backup; they must not contain secrets.
- Only the user's entered source text and prompt instructions are sent to the provider on explicit action; document content is never read or sent automatically.
- Provider requests are non-streaming, not cancellable, and rely on the existing provider/model discovery configuration; timeout/rate-limit/auth/network failures show typed messages and Retry.
- The earlier illustrative `TASK_PROTOCOL.md` split (`TRANSLATOR-001` auto-detection only, `TRANSLATOR-002` manual source, `TRANSLATOR-003` target) was not used; the user authorized the full Translator requirements section as one task recorded as `TRANSLATOR-001`.
- Follow-up (2026-12-27): the Translator was moved out of the shell navigation to a Home quick action and top-level full-screen route; list navigation stays at four destinations, and the Translator keeps a clear back/home path.
- Deferred: local/on-device translation engines, automatic document translation or "translate this document" from the viewer, streaming/cancel, history search/clear/delete/export, separate detected-language display, encrypted history, and assistant/editing AI execution.

## Validation notes

See `agent-system/handoffs/TRANSLATOR-001.md` for commands actually run and their results.
