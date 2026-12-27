/// Contract for platform-backed secret storage such as API keys.
///
/// Values are strings and remain local to the device. Adapters must use
/// platform-protected storage (for example the Android Keystore) and must not
/// log keys or values. Never use [KeyValueStore] for secrets.
abstract interface class SecretStore {
  /// Returns the stored secret for [key], or `null` when absent.
  Future<String?> read(String key);

  /// Stores [value] for [key], replacing any existing secret.
  Future<void> write(String key, String value);

  /// Removes [key] if present. Deleting a missing key is a no-op.
  Future<void> delete(String key);
}
