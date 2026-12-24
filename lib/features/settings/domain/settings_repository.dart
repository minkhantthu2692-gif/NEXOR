import 'app_settings.dart';

/// Loads and persists [AppSettings].
///
/// Implementations may back this with local storage or a future remote
/// adapter without changing callers.
abstract interface class SettingsRepository {
  /// Loads the saved settings, or [AppSettings.defaults] when nothing has been
  /// saved yet.
  ///
  /// Implementations report malformed stored data rather than silently
  /// discarding it, using typed failures such as `InvalidSettingsException`
  /// and `UnsupportedSettingsSchemaException`.
  Future<AppSettings> load();

  /// Persists [settings], replacing any previously saved settings.
  Future<void> save(AppSettings settings);
}
