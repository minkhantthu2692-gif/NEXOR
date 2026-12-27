import 'dart:convert';

import '../../../core/storage/key_value_store.dart';
import '../domain/ai_api_key_metadata.dart';
import '../domain/ai_configuration.dart';
import '../domain/ai_configuration_exceptions.dart';
import '../domain/ai_configuration_repository.dart';
import '../domain/ai_model.dart';
import '../domain/ai_provider.dart';
import '../domain/ai_task.dart';

/// [AiConfigurationRepository] storing one schema-versioned JSON payload in a
/// [KeyValueStore].
///
/// Only non-secret configuration is stored here. API key values belong in the
/// platform secure store.
final class KeyValueAiConfigurationRepository
    implements AiConfigurationRepository {
  KeyValueAiConfigurationRepository(
    this._store, {
    this.storageKey = defaultStorageKey,
  });

  /// Default key under which the JSON payload is stored.
  static const String defaultStorageKey = 'app.ai.configuration';

  /// Schema version written by this build and accepted on load.
  static const int currentSchemaVersion = 1;

  final KeyValueStore _store;
  final String storageKey;

  @override
  Future<AiConfiguration> load() async {
    final raw = await _store.read(storageKey);
    if (raw == null) {
      return AiConfiguration.empty();
    }
    return _decode(raw);
  }

  @override
  Future<void> save(AiConfiguration configuration) async {
    await _store.write(storageKey, _encode(configuration));
  }

  String _encode(AiConfiguration configuration) {
    return jsonEncode(<String, Object>{
      'schemaVersion': currentSchemaVersion,
      'providers': <Map<String, Object>>[
        for (final provider in configuration.providers)
          <String, Object>{
            'id': provider.id,
            'type': provider.type.storageKey,
            'label': provider.label,
            if (provider.baseUrl != null) 'baseUrl': provider.baseUrl!,
          },
      ],
      'apiKeys': <Map<String, Object>>[
        for (final key in configuration.apiKeys)
          <String, Object>{
            'id': key.id,
            'providerId': key.providerId,
            'label': key.label,
            'status': key.status.storageKey,
            if (key.checkedAt != null)
              'checkedAt': key.checkedAt!.toIso8601String(),
          },
      ],
      if (configuration.defaultModel != null)
        'defaultModel': _encodeModelRef(configuration.defaultModel!),
      'taskOverrides': <String, Object>{
        for (final entry in configuration.taskOverrides.entries)
          entry.key.storageKey: _encodeModelRef(entry.value),
      },
    });
  }

  Map<String, Object> _encodeModelRef(AiModelRef ref) {
    return <String, Object>{
      'providerId': ref.providerId,
      'modelId': ref.modelId,
    };
  }

  AiConfiguration _decode(String raw) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException catch (error) {
      throw InvalidAiConfigurationException(
        'Malformed AI configuration JSON: ${error.message}',
      );
    }
    if (parsed is! Map<String, Object?>) {
      throw const InvalidAiConfigurationException(
        'AI configuration payload must be a JSON object.',
      );
    }

    final schemaVersion = parsed['schemaVersion'];
    if (schemaVersion is! int) {
      throw const InvalidAiConfigurationException(
        'schemaVersion must be an integer.',
      );
    }
    if (schemaVersion != currentSchemaVersion) {
      throw UnsupportedAiConfigurationSchemaException(
        foundVersion: schemaVersion,
        supportedVersion: currentSchemaVersion,
      );
    }
    _expectKnownKeys(
      parsed,
      const <String>{
        'schemaVersion',
        'providers',
        'apiKeys',
        'defaultModel',
        'taskOverrides',
      },
      'AI configuration',
    );

    final providers = _decodeProviders(parsed['providers']);
    final apiKeys = _decodeApiKeys(parsed['apiKeys']);
    final defaultModel = _decodeOptionalModelRef(
      parsed,
      'defaultModel',
    );
    final taskOverrides = _decodeTaskOverrides(parsed['taskOverrides']);

    return AiConfiguration(
      providers: providers,
      apiKeys: apiKeys,
      defaultModel: defaultModel,
      taskOverrides: taskOverrides,
    );
  }

  List<AiProvider> _decodeProviders(Object? raw) {
    if (raw is! List<Object?>) {
      throw const InvalidAiConfigurationException(
        'providers must be a JSON array.',
      );
    }
    return <AiProvider>[
      for (final item in raw) _decodeProvider(item),
    ];
  }

  AiProvider _decodeProvider(Object? raw) {
    final map = _expectObject(raw, 'provider');
    _expectKnownKeys(
      map,
      const <String>{'id', 'type', 'label', 'baseUrl'},
      'provider',
    );
    final id = _requireString(map, 'id', 'provider');
    final typeKey = _requireString(map, 'type', 'provider');
    final type = AiProviderType.fromStorageKey(typeKey);
    if (type == null) {
      throw InvalidAiConfigurationException(
        'provider has unsupported type: $typeKey',
      );
    }
    final label = _requireString(map, 'label', 'provider');
    final baseUrl = _optionalString(map, 'baseUrl', 'provider');
    return AiProvider(
      id: id,
      type: type,
      label: label,
      baseUrl: baseUrl,
    );
  }

  List<AiApiKeyMetadata> _decodeApiKeys(Object? raw) {
    if (raw is! List<Object?>) {
      throw const InvalidAiConfigurationException(
        'apiKeys must be a JSON array.',
      );
    }
    return <AiApiKeyMetadata>[
      for (final item in raw) _decodeApiKey(item),
    ];
  }

  AiApiKeyMetadata _decodeApiKey(Object? raw) {
    final map = _expectObject(raw, 'apiKey');
    _expectKnownKeys(
      map,
      const <String>{'id', 'providerId', 'label', 'status', 'checkedAt'},
      'apiKey',
    );
    final id = _requireString(map, 'id', 'apiKey');
    final providerId = _requireString(map, 'providerId', 'apiKey');
    final label = _requireString(map, 'label', 'apiKey');
    final statusKey = _requireString(map, 'status', 'apiKey');
    final status = AiKeyHealthStatus.fromStorageKey(statusKey);
    if (status == null) {
      throw InvalidAiConfigurationException(
        'apiKey has unsupported status: $statusKey',
      );
    }
    final checkedAt = _optionalUtcTimestamp(map, 'checkedAt', 'apiKey');
    return AiApiKeyMetadata(
      id: id,
      providerId: providerId,
      label: label,
      status: status,
      checkedAt: checkedAt,
    );
  }

  AiModelRef? _decodeOptionalModelRef(
    Map<String, Object?> map,
    String field,
  ) {
    if (!map.containsKey(field) || map[field] == null) {
      return null;
    }
    return _decodeModelRef(map[field], field);
  }

  AiModelRef _decodeModelRef(Object? raw, String context) {
    final map = _expectObject(raw, context);
    _expectKnownKeys(
      map,
      const <String>{'providerId', 'modelId'},
      context,
    );
    return AiModelRef(
      providerId: _requireString(map, 'providerId', context),
      modelId: _requireString(map, 'modelId', context),
    );
  }

  Map<AiTask, AiModelRef> _decodeTaskOverrides(Object? raw) {
    final map = _expectObject(raw, 'taskOverrides');
    final overrides = <AiTask, AiModelRef>{};
    for (final entry in map.entries) {
      final task = AiTask.fromStorageKey(entry.key);
      if (task == null) {
        throw InvalidAiConfigurationException(
          'taskOverrides has unsupported task: ${entry.key}',
        );
      }
      overrides[task] = _decodeModelRef(entry.value, 'taskOverrides');
    }
    return overrides;
  }

  Map<String, Object?> _expectObject(Object? raw, String context) {
    if (raw is! Map<String, Object?>) {
      throw InvalidAiConfigurationException(
        '$context must be a JSON object.',
      );
    }
    return raw;
  }

  void _expectKnownKeys(
    Map<String, Object?> map,
    Set<String> allowed,
    String context,
  ) {
    for (final key in map.keys) {
      if (!allowed.contains(key)) {
        throw InvalidAiConfigurationException(
          '$context has unknown field: $key',
        );
      }
    }
  }

  String _requireString(
    Map<String, Object?> map,
    String field,
    String context,
  ) {
    final value = map[field];
    if (value is! String) {
      throw InvalidAiConfigurationException(
        '$context.$field must be a string.',
      );
    }
    return value;
  }

  String? _optionalString(
    Map<String, Object?> map,
    String field,
    String context,
  ) {
    if (!map.containsKey(field) || map[field] == null) {
      return null;
    }
    return _requireString(map, field, context);
  }

  DateTime? _optionalUtcTimestamp(
    Map<String, Object?> map,
    String field,
    String context,
  ) {
    if (!map.containsKey(field) || map[field] == null) {
      return null;
    }
    final raw = _requireString(map, field, context);
    if (!raw.endsWith('Z')) {
      throw InvalidAiConfigurationException(
        '$context.$field must be a UTC timestamp.',
      );
    }
    final parsed = DateTime.tryParse(raw);
    if (parsed == null || !parsed.isUtc) {
      throw InvalidAiConfigurationException(
        '$context.$field must be a valid UTC timestamp.',
      );
    }
    return parsed;
  }
}
