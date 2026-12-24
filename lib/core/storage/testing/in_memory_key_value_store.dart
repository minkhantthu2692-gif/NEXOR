import '../key_value_store.dart';

/// In-memory [KeyValueStore] test double.
///
/// Not intended for production persistence; data is lost when the instance is
/// discarded.
final class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    if (key.isEmpty) {
      throw ArgumentError.value(key, 'key', 'must not be empty');
    }
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  @override
  Future<void> clear() async {
    _values.clear();
  }

  @override
  Future<Set<String>> keys() async => Set<String>.unmodifiable(_values.keys);
}
