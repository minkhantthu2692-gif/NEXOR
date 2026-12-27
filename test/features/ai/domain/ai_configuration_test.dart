import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/ai/domain/ai_api_key_metadata.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration_exceptions.dart';
import 'package:universal_document_studio/features/ai/domain/ai_model.dart';
import 'package:universal_document_studio/features/ai/domain/ai_model_option.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider_gateway.dart';
import 'package:universal_document_studio/features/ai/domain/ai_task.dart';

void main() {
  final checkedAt = DateTime.utc(2026, 12, 27, 10, 30);

  AiProvider gemini() {
    return AiProvider(
      id: 'provider-1',
      type: AiProviderType.gemini,
      label: 'Gemini',
    );
  }

  group('AiProvider', () {
    test('normalizes supported custom OpenAI-compatible base URLs', () {
      expect(
        AiProvider.normalizeCustomBaseUrl('  https://API.Example.com/v1/// '),
        'https://api.example.com/v1',
      );
      expect(
        AiProvider.normalizeCustomBaseUrl('http://localhost:11434/v1/'),
        'http://localhost:11434/v1',
      );
      expect(
        AiProvider.normalizeCustomBaseUrl('http://127.0.0.1:8080'),
        'http://127.0.0.1:8080',
      );
    });

    test('rejects unsafe or malformed custom base URLs', () {
      for (final raw in <String>[
        '',
        'api.example.com',
        'http://api.example.com/v1',
        'https://user:pass@api.example.com/v1',
        'https://api.example.com/v1?key=1',
        'https://api.example.com/v1#fragment',
        'ftp://api.example.com/v1',
      ]) {
        expect(
          () => AiProvider.normalizeCustomBaseUrl(raw),
          throwsA(isA<InvalidAiConfigurationException>()),
          reason: raw,
        );
      }
    });

    test('requires a base URL only for custom providers', () {
      expect(
        () => AiProvider(
          id: 'custom',
          type: AiProviderType.openAiCompatible,
          label: 'Custom',
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      expect(
        () => AiProvider(
          id: 'gemini',
          type: AiProviderType.gemini,
          label: 'Gemini',
          baseUrl: 'https://example.com',
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      final custom = AiProvider(
        id: 'custom',
        type: AiProviderType.openAiCompatible,
        label: ' Custom ',
        baseUrl: 'https://example.com/v1/',
      );
      expect(custom.label, 'Custom');
      expect(custom.baseUrl, 'https://example.com/v1');
    });

    test('trims fields and rejects blank or overlong values', () {
      final provider = AiProvider(
        id: ' provider-1 ',
        type: AiProviderType.groq,
        label: ' Groq ',
      );
      expect(provider.id, 'provider-1');
      expect(provider.label, 'Groq');
      expect(
        () => AiProvider(
          id: ' ',
          type: AiProviderType.groq,
          label: 'Groq',
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      expect(
        () => AiProvider(
          id: 'id',
          type: AiProviderType.groq,
          label: ' ',
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
    });

    test('storage keys round-trip for every provider type', () {
      for (final type in AiProviderType.values) {
        expect(AiProviderType.fromStorageKey(type.storageKey), type);
      }
      expect(AiProviderType.fromStorageKey('unknown'), isNull);
    });
  });

  group('AiModelRef and AiModelOption', () {
    test('trims and validates model references', () {
      final ref = AiModelRef(
        providerId: ' provider ',
        modelId: ' gemini-pro ',
      );
      expect(ref.providerId, 'provider');
      expect(ref.modelId, 'gemini-pro');
      expect(ref, AiModelRef(providerId: 'provider', modelId: 'gemini-pro'));
      expect(
        () => AiModelRef(providerId: ' ', modelId: 'model'),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      expect(
        () => AiModelRef(providerId: 'provider', modelId: ' '),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      expect(
        () => AiModelRef(providerId: 'provider', modelId: 'x' * 201),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
    });

    test('model option prefers a non-blank display name', () {
      final ref = AiModelRef(providerId: 'provider', modelId: 'model-id');
      expect(AiModelOption(ref: ref).label, 'model-id');
      expect(
        AiModelOption(ref: ref, displayName: '  ').label,
        'model-id',
      );
      expect(
        AiModelOption(ref: ref, displayName: ' Model Name ').label,
        'Model Name',
      );
    });
  });

  group('AiApiKeyMetadata', () {
    test('untested keys cannot carry a timestamp', () {
      expect(
        () => AiApiKeyMetadata(
          id: 'key',
          providerId: 'provider',
          label: 'Key',
          checkedAt: checkedAt,
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
    });

    test('checked health requires a UTC timestamp', () {
      expect(
        () => AiApiKeyMetadata(
          id: 'key',
          providerId: 'provider',
          label: 'Key',
          status: AiKeyHealthStatus.healthy,
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      expect(
        () => AiApiKeyMetadata(
          id: 'key',
          providerId: 'provider',
          label: 'Key',
          status: AiKeyHealthStatus.failed,
          checkedAt: DateTime(2026, 12, 27),
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      final healthy = AiApiKeyMetadata(
        id: 'key',
        providerId: 'provider',
        label: 'Key',
        status: AiKeyHealthStatus.healthy,
        checkedAt: checkedAt,
      );
      expect(
        healthy
            .withHealth(AiKeyHealthStatus.failed, checkedAt: checkedAt)
            .status,
        AiKeyHealthStatus.failed,
      );
      expect(
        AiKeyHealthStatus.fromStorageKey(AiKeyHealthStatus.failed.storageKey),
        AiKeyHealthStatus.failed,
      );
    });
  });

  group('AiConfiguration', () {
    test('validates references and duplicate ids', () {
      final provider = gemini();
      expect(
        () => AiConfiguration(
          providers: <AiProvider>[provider, provider],
          apiKeys: const <AiApiKeyMetadata>[],
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      expect(
        () => AiConfiguration(
          providers: <AiProvider>[provider],
          apiKeys: <AiApiKeyMetadata>[
            AiApiKeyMetadata(
              id: 'key',
              providerId: 'missing',
              label: 'Key',
            ),
          ],
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      expect(
        () => AiConfiguration(
          providers: <AiProvider>[provider],
          apiKeys: const <AiApiKeyMetadata>[],
          defaultModel: AiModelRef(providerId: 'missing', modelId: 'model'),
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
      expect(
        () => AiConfiguration(
          providers: <AiProvider>[provider],
          apiKeys: const <AiApiKeyMetadata>[],
          taskOverrides: <AiTask, AiModelRef>{
            AiTask.assistant: AiModelRef(
              providerId: 'missing',
              modelId: 'model',
            ),
          },
        ),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
    });

    test('keeps collections unmodifiable and copies defensively', () {
      final provider = gemini();
      final model = AiModelRef(providerId: provider.id, modelId: 'gemini-pro');
      final config = AiConfiguration(
        providers: <AiProvider>[provider],
        apiKeys: <AiApiKeyMetadata>[
          AiApiKeyMetadata(id: 'key', providerId: provider.id, label: 'Key'),
        ],
        defaultModel: model,
        taskOverrides: <AiTask, AiModelRef>{AiTask.assistant: model},
      );

      expect(() => config.providers.add(provider), throwsUnsupportedError);
      expect(() => config.apiKeys.clear(), throwsUnsupportedError);
      expect(
        () => config.taskOverrides[AiTask.editor] = model,
        throwsUnsupportedError,
      );
      expect(config.keysForProvider(provider.id), hasLength(1));
      expect(config.providerById(provider.id), provider);
      expect(config.apiKeyById('key')?.label, 'Key');
    });

    test('per-task overrides are optional and fall back to global default', () {
      final provider = gemini();
      final global = AiModelRef(providerId: provider.id, modelId: 'global');
      final override = AiModelRef(providerId: provider.id, modelId: 'editor');
      final config = AiConfiguration(
        providers: <AiProvider>[provider],
        apiKeys: const <AiApiKeyMetadata>[],
        defaultModel: global,
        taskOverrides: <AiTask, AiModelRef>{AiTask.editor: override},
      );

      expect(config.effectiveModelFor(AiTask.assistant), global);
      expect(config.effectiveModelFor(AiTask.translator), global);
      expect(config.effectiveModelFor(AiTask.editor), override);
      expect(config.copyWith(defaultModel: null).defaultModel, isNull);
      expect(
        config.copyWith(defaultModel: null).effectiveModelFor(AiTask.editor),
        override,
      );
    });
  });

  group('AiDiscoveredModel', () {
    test('trims model metadata', () {
      final model = AiDiscoveredModel(
        modelId: ' model ',
        displayName: ' Name ',
      );
      expect(model.modelId, 'model');
      expect(model.displayName, 'Name');
      expect(
        AiDiscoveredModel(modelId: 'model', displayName: ' ').displayName,
        isNull,
      );
      expect(
        () => AiDiscoveredModel(modelId: ' '),
        throwsA(isA<InvalidAiConfigurationException>()),
      );
    });
  });
}
