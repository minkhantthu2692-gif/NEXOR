import 'ai_configuration.dart';

/// Loads and persists non-secret [AiConfiguration].
///
/// Implementations must never store API key values in this repository; keys
/// belong in the platform secure store.
abstract interface class AiConfigurationRepository {
  /// Loads the saved configuration, or an empty configuration when nothing has
  /// been saved yet.
  Future<AiConfiguration> load();

  /// Persists [configuration], replacing any previously saved configuration.
  Future<void> save(AiConfiguration configuration);
}
