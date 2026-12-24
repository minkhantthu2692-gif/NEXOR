/// Contract for a small, app-owned key/value store such as settings or
/// metadata.
///
/// Values are strings; callers own JSON or typed encoding. This interface is
/// local-first and adapters may later be backed by preferences, SQLite, or a
/// remote implementation without changing callers.
///
/// Never store API keys, tokens, or other secrets here; use a dedicated
/// Android Keystore-backed secure storage adapter when that feature is
/// authorized.
abstract interface class KeyValueStore {
  /// Returns the stored value for [key], or `null` when absent.
  Future<String?> read(String key);

  /// Stores [value] for [key], replacing any existing value.
  Future<void> write(String key, String value);

  /// Removes [key] if present. Deleting a missing key is a no-op.
  Future<void> delete(String key);

  /// Removes every key/value pair.
  Future<void> clear();

  /// Returns a snapshot of all currently stored keys.
  Future<Set<String>> keys();
}
