import '../secret_store.dart';

/// In-memory [SecretStore] test double.
///
/// This is intentionally not encrypted and is for tests and development only.
final class InMemorySecretStore implements SecretStore {
  final Map<String, String> _values = <String, String>{};

  /// Returns a copy of the stored keys for test assertions.
  Set<String> get keys => Set<String>.unmodifiable(_values.keys);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}
