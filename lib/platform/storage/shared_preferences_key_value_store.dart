import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/key_value_store.dart';

/// [KeyValueStore] backed by Flutter's [SharedPreferencesAsync] plugin.
///
/// On Android this is the plugin's DataStore-backed preferences namespace.
/// Values persist across process restarts while app data remains installed.
/// This store owns that preference namespace; [clear] removes all keys visible
/// to it. Do not store secrets here; use a Keystore-backed adapter instead.
final class SharedPreferencesKeyValueStore implements KeyValueStore {
  SharedPreferencesKeyValueStore() : _preferences = SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) {
    return _preferences.setString(key, value);
  }

  @override
  Future<void> delete(String key) => _preferences.remove(key);

  @override
  Future<void> clear() async {
    final keys = await _preferences.getKeys();
    if (keys.isEmpty) {
      return;
    }
    await _preferences.clear(allowList: keys);
  }

  @override
  Future<Set<String>> keys() => _preferences.getKeys();
}
