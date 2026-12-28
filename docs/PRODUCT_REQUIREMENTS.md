# Product Requirements

## Primary modules

- Home dashboard and local analytics
- Projects and document library
- Document reader and annotations
- Custom structured rich-text editor
- Import, extraction, OCR, reconstruction, and export
- Document and QR scanner
- General AI assistant (optional BYOK)
- Translator (optional AI/provider-backed, with manual and automatic source selection)
- Reader TTS (system TTS baseline, optional AI TTS)
- Settings, theme, storage, backup, cache, and accessibility

## Supported format targets

PDF, DOCX, PPTX, TXT, HTML, Markdown, and common image formats. Support is capability-based: each format/operation must have a declared support level and tests. Do not claim full fidelity until validated.

## Scanner requirements

- Document and QR scanner as a primary module.
- Honest camera and permission states.

Implementation status: SCANNER-001 (ADR-045) and SCANNER-002 (ADR-046) implement the Scanner page foundation and real camera-access states: Document scan and QR code scan entries on `/scanner` with checking, unavailable, denied, permanently denied, granted, and error states, behind the pure-Dart `ScannerGateway` contract; the runtime app declares the Android `CAMERA` permission and checks/requests it through `permission_handler` (`CameraPermissionScannerGateway`). Camera preview, capture, QR decoding, OCR, and saving scanned documents are not implemented yet.

## Translator requirements

- Source language: Auto Detect and manual selection.
- Target language: manual selection.
- Searchable language picker.
- Frequently used and recent languages.
- Translation history stored locally.
- Retry and copy actions.
- Built-in prompt styles categorized by purpose, plus custom prompts.
- Default input limit: 6,000 characters, configurable in Settings.
- Enforce the limit before sending a request.
- Explain that language coverage and quality depend on the selected engine/provider.

Implementation status: TRANSLATOR-001 (ADR-044) implements these requirements as an optional BYOK provider-backed translator (Gemini `generateContent` and OpenAI-style chat completions using the configured `translator`/global model and `SecretStore` keys), with local-only translation history and custom-prompt storage and a translator input limit in Settings (default 6,000 characters, bounds 100–50000). Local/on-device translation engines, automatic document translation, streaming/cancel, and history management/search remain future work.

## AI assistant requirements

- Optional BYOK providers: Gemini, OpenRouter, Groq, and configurable OpenAI-compatible endpoints.
- Multiple keys per provider.
- Key testing/health metadata without exposing secrets.
- Dynamic model discovery when provider APIs support it; no hardcoded model catalog.
- Global default model configuration plus per-task overrides.
- Chat sessions, attachments, speech-to-text, streaming where supported, stop/retry/regenerate, and local chat history.
- Enter inserts a newline by default; dedicated Send action sends. Keyboard behavior configurable.
- Future local AI support is an extension point, not an initial dependency.

## Dashboard

Show actionable summaries, recent projects/documents, quick actions, storage usage, and local analytics charts. Analytics must be computed from local records and must not require AI.

## Settings

Theme mode, dynamic wallpaper color where supported, complete Material tonal-role custom palettes (20 built-in seed-color palettes implemented by THEME-003), font family/scale, haptics, animation/transition preferences, system bar appearance within Android limitations, app icon options where supported, cache controls, storage locations/SAF permissions, backup/restore, browser preference, OCR language packs, and AI provider/key/model configuration.

## Background work

Use persisted task records and checkpoints. Notify users about long-running import/render/OCR/export/AI/TTS tasks where Android permits. Choose WorkManager, foreground service, isolates, or native execution according to task type and Android restrictions. Never promise that Android will keep arbitrary background work alive indefinitely.

## UI design

Reference screenshots are conceptual only. Agents may improve hierarchy, labels, spacing, layout, contextual actions, overflow menus, and accessibility. The only allowed visual language is Google Material 3 / Material Expressive. Do not copy screenshots pixel-for-pixel and do not mix unrelated design systems.
