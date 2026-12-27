import 'ai_api_key_metadata.dart';
import 'ai_configuration_exceptions.dart';
import 'ai_model.dart';
import 'ai_provider.dart';
import 'ai_task.dart';

const Object _unset = Object();

/// Non-secret AI configuration: providers, key metadata, global default model,
/// and optional per-task model overrides.
///
/// API key values are never stored in this object; they live in a platform
/// secure store keyed by [AiApiKeyMetadata.id].
final class AiConfiguration {
  factory AiConfiguration({
    required List<AiProvider> providers,
    required List<AiApiKeyMetadata> apiKeys,
    AiModelRef? defaultModel,
    Map<AiTask, AiModelRef> taskOverrides = const <AiTask, AiModelRef>{},
  }) {
    final providerIds = <String>{};
    for (final provider in providers) {
      if (!providerIds.add(provider.id)) {
        throw InvalidAiConfigurationException(
          'Duplicate provider id: ${provider.id}',
        );
      }
    }

    final keyIds = <String>{};
    for (final key in apiKeys) {
      if (!keyIds.add(key.id)) {
        throw InvalidAiConfigurationException(
          'Duplicate API key id: ${key.id}',
        );
      }
      if (!providerIds.contains(key.providerId)) {
        throw InvalidAiConfigurationException(
          'API key ${key.id} references unknown provider '
          '${key.providerId}.',
        );
      }
    }

    if (defaultModel != null &&
        !providerIds.contains(defaultModel.providerId)) {
      throw InvalidAiConfigurationException(
        'Default model references unknown provider '
        '${defaultModel.providerId}.',
      );
    }
    for (final entry in taskOverrides.entries) {
      if (!providerIds.contains(entry.value.providerId)) {
        throw InvalidAiConfigurationException(
          '${entry.key.label} override references unknown provider '
          '${entry.value.providerId}.',
        );
      }
    }

    return AiConfiguration._(
      providers: List<AiProvider>.unmodifiable(providers),
      apiKeys: List<AiApiKeyMetadata>.unmodifiable(apiKeys),
      defaultModel: defaultModel,
      taskOverrides: Map<AiTask, AiModelRef>.unmodifiable(taskOverrides),
    );
  }

  const AiConfiguration._({
    required this.providers,
    required this.apiKeys,
    required this.defaultModel,
    required this.taskOverrides,
  });

  /// Empty configuration for a fresh install.
  static AiConfiguration empty() {
    return AiConfiguration(
      providers: const <AiProvider>[],
      apiKeys: const <AiApiKeyMetadata>[],
    );
  }

  final List<AiProvider> providers;
  final List<AiApiKeyMetadata> apiKeys;

  /// Global default model used by every AI task unless overridden.
  final AiModelRef? defaultModel;

  /// Optional per-task overrides; absent tasks fall back to [defaultModel].
  final Map<AiTask, AiModelRef> taskOverrides;

  AiProvider? providerById(String providerId) {
    for (final provider in providers) {
      if (provider.id == providerId) {
        return provider;
      }
    }
    return null;
  }

  AiApiKeyMetadata? apiKeyById(String keyId) {
    for (final key in apiKeys) {
      if (key.id == keyId) {
        return key;
      }
    }
    return null;
  }

  List<AiApiKeyMetadata> keysForProvider(String providerId) {
    return List<AiApiKeyMetadata>.unmodifiable(
      apiKeys.where((key) => key.providerId == providerId),
    );
  }

  /// Returns the effective model for [task]: its override when present, else
  /// the global default, else `null`.
  AiModelRef? effectiveModelFor(AiTask task) {
    return taskOverrides[task] ?? defaultModel;
  }

  AiConfiguration copyWith({
    List<AiProvider>? providers,
    List<AiApiKeyMetadata>? apiKeys,
    Object? defaultModel = _unset,
    Map<AiTask, AiModelRef>? taskOverrides,
  }) {
    return AiConfiguration(
      providers: providers ?? this.providers,
      apiKeys: apiKeys ?? this.apiKeys,
      defaultModel: identical(defaultModel, _unset)
          ? this.defaultModel
          : defaultModel as AiModelRef?,
      taskOverrides: taskOverrides ?? this.taskOverrides,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AiConfiguration &&
            runtimeType == other.runtimeType &&
            _listEquals(providers, other.providers) &&
            _listEquals(apiKeys, other.apiKeys) &&
            defaultModel == other.defaultModel &&
            _mapEquals(taskOverrides, other.taskOverrides);
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(providers),
        Object.hashAll(apiKeys),
        defaultModel,
        Object.hashAllUnordered(
          taskOverrides.entries.map(
            (entry) => Object.hash(entry.key, entry.value),
          ),
        ),
      );

  @override
  String toString() {
    return 'AiConfiguration(providers: $providers, apiKeys: $apiKeys, '
        'defaultModel: $defaultModel, taskOverrides: $taskOverrides)';
  }
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

bool _mapEquals<K, V>(Map<K, V> a, Map<K, V> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || b[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}
