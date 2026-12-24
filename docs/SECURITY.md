# Security and Privacy

- Initial user data remains local to the device.
- No analytics telemetry or cloud sync unless separately authorized.
- API keys are secrets: use Android Keystore-backed secure storage; mask in UI; never log; never include in crash reports. Never store secrets in the `KeyValueStore` / `shared_preferences` adapter, which is unencrypted app-private storage.
- Treat imported files as untrusted input. Validate size, type signatures, parser errors, and decompression limits.
- Avoid path traversal and unsafe temporary-file handling.
- Preserve original imports and use managed working copies.
- Apply least-privilege Android permissions and prefer Storage Access Framework.
- Backup archives must avoid leaking credentials; make inclusion/exclusion behavior explicit.
- AI requests send user-selected content to the configured provider. Clearly disclose this at the point of use and require user action.
- Do not send document content to AI automatically.
