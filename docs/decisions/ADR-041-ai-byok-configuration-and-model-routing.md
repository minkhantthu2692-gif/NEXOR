# ADR-041: BYOK AI configuration, secure key storage, and dynamic model routing

- Status: Accepted
- Date: 2026-12-27
- Related task: AI-001
- Related ADRs: ADR-009, ADR-010, ADR-011, ADR-013, ADR-038, ADR-040

## Context

NEXOR requires optional BYOK AI support with Gemini, OpenRouter, Groq, and configurable OpenAI-compatible endpoints. Settings must let users add providers, store multiple API keys per provider, test keys, discover models dynamically without a hardcoded model catalog, select one global default model, and optionally override the model per AI task (assistant, translator, editor). Core document workflows must remain useful without AI or network access.

`KeyValueStore` is unencrypted app-private storage and must never hold API keys. No secure-storage or AI-provider contract existed before this task, and no model availability data may be hardcoded in the app.

## Decision

- Add a pure-Dart `SecretStore` contract in `lib/core/storage/secret_store.dart` with `read`, `write`, and `delete`, plus `SecretStorageOperationException` in `lib/core/errors/secret_storage_exceptions.dart`. Add an in-memory test double and an `AndroidKeystoreSecretStore` adapter over a `MethodChannel` (`com.nexor.universal_document_studio/secure_storage`).
- Add a custom Kotlin `SecureStorageBridge` attached in `MainActivity`. It generates or reuses a 256-bit AES key in `AndroidKeyStore` (alias `nexor.secret_store.v1`, AES/GCM/NoPadding, randomized encryption, `setUnlockedDeviceRequired(false)` on Android P+) and stores only Base64 IV plus ciphertext in app-private native preferences. Plaintext values cross the method channel only for the requested operation and are never logged.
- Keep non-secret AI configuration in `AiConfiguration` under `app.ai.configuration` as schema-versioned JSON (`schemaVersion: 1`) through `KeyValueAiConfigurationRepository`. It stores provider definitions, key metadata (id, providerId, label, health status, optional UTC checkedAt), an optional global `defaultModel`, and optional `taskOverrides`. API key values are stored only in `SecretStore` under `ai.apiKey.<keyId>`. Loading validates types, known/required fields, UTC timestamps, and references; unsupported versions fail without overwriting stored data.
- Model `AiProviderType` values as Gemini, OpenRouter, Groq, and OpenAI-compatible. Built-in endpoints are fixed by the gateway; OpenAI-compatible providers require an HTTPS base URL (HTTP permitted only for loopback hosts), with credentials, query strings, fragments, and blank values rejected.
- Define `AiProviderGateway` and implement live discovery in `HttpAiProviderGateway` using an injectable `AiHttpTransport` backed by `dart:io` `HttpClient`. Discovery calls Gemini `/v1beta/models?pageSize=1000` with `x-goog-api-key` and filters to `generateContent`; OpenRouter checks `/api/v1/key` then lists `/api/v1/models`; Groq lists `/openai/v1/models`; OpenAI-compatible endpoints call `<baseUrl>/models`. Status and shape failures become typed `AiProviderException` kinds without exposing response bodies or API keys.
- Add pure-Dart `AiConfigurationController` with loading/ready/error state, serialized mutations, add/remove providers and keys, key testing, per-provider model refresh with fallback across keys and health metadata updates, global default and optional per-task overrides, and reset-to-empty recovery. Key/DNS/HTTP failures map to typed non-secret messages; `addKey` rolls back a newly written secret if config persistence fails.
- Add a Material 3 `AiSettingsSection` rendered inside `SettingsPage`: add-provider dialog, per-provider cards, obscured key-entry dialogs on add, Test/Remove actions, Refresh models, global default model picker, and optional per-task override pickers that can return to `Uses global default`. No changes were made to the existing settings JSON schema or document schema.
- No new Flutter/Dart dependencies are admitted; `dart:io` and the Android Keystore bridge cover transport and secure storage.

## Rationale

Separating secret values from non-secret metadata keeps settings JSON portable, inspectable, and backup-safe while confining key material to Android Keystore-backed encryption. Making model discovery a gateway contract prevents hardcoded catalogs and supports provider change without app releases. A global default plus optional per-task overrides matches the product requirement that model usage defaults globally while overrides stay optional. Using Dart's SDK HTTP client avoids adding a package before a concrete need is proven.

## Consequences

- Users can configure optional BYOK providers, multiple keys per provider, verify key health, discover live models, choose one global default model, and optionally override models per task; all other document workflows continue without AI configuration.
- API key plaintext is never persisted in settings JSON, app documents, logs, or test fixtures. The Android bridge stores encrypted blobs in app-private native preferences; Android auto-backup may include ciphertext that cannot be decrypted after restore because the Keystore key is device-bound.
- Removing a provider deletes its keys' secrets before saving the updated config, and removing a key deletes its secret before saving; a save failure after deletion can leave a secret removed without the config update, while `addKey` rolls back new secrets on save failure.
- Discovered models exist only in memory for the current session; persisted model references remain selectable after restart before discovery runs again.
- No AI request execution, chat, translation, editing, or document-content transmission is implemented by this task. Those remain separate authorized tasks.
- No device/emulator was attached, so on-device Keystore, method-channel, and real provider network flows are validated by unit tests and a debug APK build only.

## Validation notes

See `agent-system/handoffs/AI-001.md` for commands actually run and their results.
