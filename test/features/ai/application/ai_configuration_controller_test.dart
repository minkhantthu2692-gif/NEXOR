import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/errors/secret_storage_exceptions.dart';
import 'package:universal_document_studio/core/storage/secret_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_secret_store.dart';
import 'package:universal_document_studio/features/ai/application/ai_configuration_controller.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/ai/domain/ai_api_key_metadata.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration_exceptions.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration_repository.dart';
import 'package:universal_document_studio/features/ai/domain/ai_model.dart';
import 'package:universal_document_studio/features/ai/domain/ai_model_option.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider_gateway.dart';
import 'package:universal_document_studio/features/ai/domain/ai_task.dart';

final class _FakeGateway implements AiProviderGateway {
  Future<List<AiDiscoveredModel>> Function(AiProvider provider, String apiKey)?
      handler;
  final List<String> receivedKeys = <String>[];

  @override
  Future<List<AiDiscoveredModel>> discoverModels({
    required AiProvider provider,
    required String apiKey,
  }) async {
    receivedKeys.add(apiKey);
    final current = handler;
    if (current != null) {
      return current(provider, apiKey);
    }
    return <AiDiscoveredModel>[
      AiDiscoveredModel(
        modelId: '${provider.type.storageKey}-model',
        displayName: '${provider.type.label} Model',
      ),
    ];
  }
}

final class _FailOnSaveRepository implements AiConfigurationRepository {
  _FailOnSaveRepository(this.inner, {required this.failOnSave});

  final AiConfigurationRepository inner;
  final int failOnSave;
  int saveCount = 0;

  @override
  Future<AiConfiguration> load() => inner.load();

  @override
  Future<void> save(AiConfiguration configuration) async {
    saveCount++;
    if (saveCount == failOnSave) {
      throw const AiOperationException('disk full');
    }
    await inner.save(configuration);
  }
}

final class _FlakyLoadRepository implements AiConfigurationRepository {
  bool failLoad = true;
  AiConfiguration stored = AiConfiguration.empty();

  @override
  Future<AiConfiguration> load() async {
    if (failLoad) {
      throw const InvalidAiConfigurationException('damaged');
    }
    return stored;
  }

  @override
  Future<void> save(AiConfiguration configuration) async {
    stored = configuration;
  }
}

final class _FailingSecretStore implements SecretStore {
  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {
    throw const SecretStorageOperationException('write', cause: 'unavailable');
  }

  @override
  Future<void> delete(String key) async {}
}

void main() {
  late InMemoryKeyValueStore keyValueStore;
  late KeyValueAiConfigurationRepository repository;
  late InMemorySecretStore secretStore;
  late _FakeGateway gateway;
  late AiConfigurationController controller;
  var nextId = 0;

  DateTime clock() => DateTime.utc(2026, 12, 27, 10, 30);

  AiConfigurationController buildController({
    AiConfigurationRepository? repositoryOverride,
    SecretStore? secretStoreOverride,
    _FakeGateway? gatewayOverride,
  }) {
    return AiConfigurationController(
      repository: repositoryOverride ?? repository,
      secretStore: secretStoreOverride ?? secretStore,
      providerGateway: gatewayOverride ?? gateway,
      clock: clock,
      idGenerator: (prefix) => '$prefix-${++nextId}',
    );
  }

  setUp(() async {
    nextId = 0;
    keyValueStore = InMemoryKeyValueStore();
    repository = KeyValueAiConfigurationRepository(keyValueStore);
    secretStore = InMemorySecretStore();
    gateway = _FakeGateway();
    controller = buildController();
    await controller.load();
  });

  tearDown(() {
    controller.dispose();
  });

  test('load starts empty and ready', () async {
    expect(controller.status, AiConfigurationStatus.ready);
    expect(controller.configuration, AiConfiguration.empty());
    expect(controller.loadError, isNull);
    expect(controller.operationError, isNull);
    expect(controller.isSaving, isFalse);
  });

  test('load reports damaged configuration and reset recovers', () async {
    final flaky = _FlakyLoadRepository();
    final failingController = buildController(repositoryOverride: flaky);
    addTearDown(failingController.dispose);

    await failingController.load();

    expect(failingController.status, AiConfigurationStatus.error);
    expect(
      failingController.loadError,
      isA<InvalidAiConfigurationException>(),
    );

    expect(await failingController.resetToDefaults(), isTrue);

    expect(failingController.status, AiConfigurationStatus.ready);
    expect(failingController.configuration, AiConfiguration.empty());
    expect(failingController.loadError, isNull);
  });

  test('mutations are ignored before load completes', () async {
    final pendingController = buildController();
    addTearDown(pendingController.dispose);

    expect(
      await pendingController.addProvider(type: AiProviderType.gemini),
      isNull,
    );
    expect(pendingController.status, AiConfigurationStatus.loading);
  });

  test('adds providers with default and custom labels and base URLs', () async {
    final gemini = await controller.addProvider(
      type: AiProviderType.gemini,
      label: '  ',
    );
    final custom = await controller.addProvider(
      type: AiProviderType.openAiCompatible,
      label: ' Local ',
      baseUrl: 'https://models.example.com/v1/',
    );

    expect(gemini?.label, 'Gemini');
    expect(gemini?.baseUrl, isNull);
    expect(custom?.label, 'Local');
    expect(custom?.baseUrl, 'https://models.example.com/v1');
    expect(controller.configuration.providers, hasLength(2));
    expect((await repository.load()).providers, hasLength(2));
  });

  test('invalid provider configuration records an operation error', () async {
    final provider = await controller.addProvider(
      type: AiProviderType.openAiCompatible,
      baseUrl: 'http://insecure.example.com/v1',
    );

    expect(provider, isNull);
    expect(controller.configuration.providers, isEmpty);
    expect(controller.operationError, isA<InvalidAiConfigurationException>());
    expect(await repository.load(), AiConfiguration.empty());
  });

  test('stores API keys only in the secret store with metadata in config',
      () async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final first = await controller.addKey(
      providerId: provider!.id,
      secret: '  secret-one  ',
      label: ' ',
    );
    final second = await controller.addKey(
      providerId: provider.id,
      secret: 'secret-two',
      label: ' Work ',
    );

    expect(first?.label, 'API key 1');
    expect(second?.label, 'Work');
    expect(
      await secretStore.read(
        AiConfigurationController.apiKeySecretKey(first!.id),
      ),
      'secret-one',
    );
    expect(gateway.receivedKeys, isEmpty);

    final raw = await keyValueStore.read(
      KeyValueAiConfigurationRepository.defaultStorageKey,
    );
    expect(raw, isNotNull);
    expect(raw, isNot(contains('secret-one')));
    expect(raw, isNot(contains('secret-two')));
    expect(controller.configuration.keysForProvider(provider.id), hasLength(2));
  });

  test('rejects invalid API keys without writing secrets', () async {
    final provider = await controller.addProvider(
      type: AiProviderType.groq,
    );

    for (final secret in <String>['', '   ', 'line\nbreak', 'x' * 4097]) {
      final result = await controller.addKey(
        providerId: provider!.id,
        secret: secret,
      );
      expect(result, isNull, reason: secret);
    }

    expect(secretStore.keys, isEmpty);
    expect(controller.configuration.apiKeys, isEmpty);
    expect(controller.operationError, isA<InvalidAiConfigurationException>());
  });

  test('rolls back a newly written secret when config save fails', () async {
    final failingController = buildController(
      repositoryOverride: _FailOnSaveRepository(repository, failOnSave: 2),
    );
    addTearDown(failingController.dispose);
    await failingController.load();

    final provider = await failingController.addProvider(
      type: AiProviderType.gemini,
    );
    final metadata = await failingController.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );

    expect(metadata, isNull);
    expect(secretStore.keys, isEmpty);
    expect(failingController.operationError?.message, 'disk full');
    expect(failingController.configuration.apiKeys, isEmpty);
  });

  test('maps secure storage failures to non-secret guidance', () async {
    final failingController = buildController(
      secretStoreOverride: _FailingSecretStore(),
    );
    addTearDown(failingController.dispose);
    await failingController.load();
    final provider = await failingController.addProvider(
      type: AiProviderType.groq,
    );

    final metadata = await failingController.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );

    expect(metadata, isNull);
    expect(
      failingController.operationError?.message,
      'Secure storage is unavailable. Please try again.',
    );
  });

  test('testKey marks keys healthy or failed and records non-secret errors',
      () async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final key = await controller.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );

    expect(await controller.testKey(key!.id), isTrue);
    var saved = controller.configuration.apiKeyById(key.id)!;
    expect(saved.status, AiKeyHealthStatus.healthy);
    expect(saved.checkedAt, clock());
    expect(gateway.receivedKeys, <String>['secret']);

    gateway.handler = (_, __) async {
      throw const AiProviderException(AiProviderErrorKind.unauthorized);
    };
    expect(await controller.testKey(key.id), isFalse);
    saved = controller.configuration.apiKeyById(key.id)!;
    expect(saved.status, AiKeyHealthStatus.failed);
    expect(
      controller.operationError?.message,
      'The API key was rejected by the provider.',
    );
    expect(controller.operationError?.message, isNot(contains('secret')));
  });

  test('testKey reports a missing stored secret', () async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final key = await controller.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );
    await secretStore.delete(
      AiConfigurationController.apiKeySecretKey(key!.id),
    );

    expect(await controller.testKey(key.id), isFalse);
    expect(
      controller.configuration.apiKeyById(key.id)!.status,
      AiKeyHealthStatus.failed,
    );
    expect(
      controller.operationError?.message,
      'The stored API key is missing. Remove it and add the key again.',
    );
    expect(gateway.receivedKeys, isEmpty);
  });

  test('refreshModels finds models and falls back across multiple keys',
      () async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final failedKey = await controller.addKey(
      providerId: provider!.id,
      secret: 'bad-secret',
    );
    final healthyKey = await controller.addKey(
      providerId: provider.id,
      secret: 'good-secret',
    );
    gateway.handler = (_, apiKey) async {
      if (apiKey == 'bad-secret') {
        throw const AiProviderException(AiProviderErrorKind.unauthorized);
      }
      return <AiDiscoveredModel>[
        AiDiscoveredModel(modelId: 'model-a', displayName: 'Model A'),
        AiDiscoveredModel(modelId: 'model-b', displayName: 'Model B'),
        AiDiscoveredModel(modelId: 'model-a', displayName: 'Duplicate'),
      ];
    };

    expect(await controller.refreshModels(provider.id), isTrue);

    expect(
      controller.isRefreshingProvider(provider.id),
      isFalse,
    );
    expect(
      controller.configuration.apiKeyById(failedKey!.id)!.status,
      AiKeyHealthStatus.failed,
    );
    expect(
      controller.configuration.apiKeyById(healthyKey!.id)!.status,
      AiKeyHealthStatus.healthy,
    );
    expect(controller.discoveredModels, <AiModelOption>[
      AiModelOption(
        ref: AiModelRef(providerId: provider.id, modelId: 'model-a'),
        displayName: 'Model A',
      ),
      AiModelOption(
        ref: AiModelRef(providerId: provider.id, modelId: 'model-b'),
        displayName: 'Model B',
      ),
    ]);
    expect(controller.availableModels, controller.discoveredModels);
    expect(await controller.refreshModels(provider.id), isTrue);
    expect(
      (await repository.load()).apiKeys.first.status,
      AiKeyHealthStatus.failed,
    );
  });

  test('refreshModels requires a key and reports provider errors', () async {
    final provider = await controller.addProvider(
      type: AiProviderType.groq,
    );

    expect(await controller.refreshModels(provider!.id), isFalse);
    expect(
      controller.operationError?.message,
      'Add an API key before loading models.',
    );

    final key = await controller.addKey(
      providerId: provider.id,
      secret: 'secret',
    );
    gateway.handler = (_, __) async {
      throw const AiProviderException(AiProviderErrorKind.network);
    };

    expect(await controller.refreshModels(provider.id), isFalse);
    expect(
      controller.operationError?.message,
      'Could not reach the provider. Check your connection and try again.',
    );
    expect(
      controller.configuration.apiKeyById(key!.id)!.status,
      AiKeyHealthStatus.failed,
    );
  });

  test('refreshModels reports missing secrets when every key is missing',
      () async {
    final provider = await controller.addProvider(
      type: AiProviderType.groq,
    );
    final key = await controller.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );
    await secretStore.delete(
      AiConfigurationController.apiKeySecretKey(key!.id),
    );

    expect(await controller.refreshModels(provider.id), isFalse);
    expect(
      controller.operationError?.message,
      'Stored API keys are missing. Remove them and add keys again.',
    );
  });

  test('global default and optional task overrides route models', () async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final global = AiModelRef(
      providerId: provider!.id,
      modelId: 'gemini-pro',
    );
    final override = AiModelRef(
      providerId: provider.id,
      modelId: 'gemini-flash',
    );

    expect(await controller.setDefaultModel(global), isTrue);
    expect(controller.effectiveModelFor(AiTask.assistant), global);
    expect(controller.effectiveModelFor(AiTask.translator), global);
    expect(
      await controller.setTaskOverride(AiTask.translator, override),
      isTrue,
    );
    expect(controller.effectiveModelFor(AiTask.translator), override);
    expect(controller.effectiveModelFor(AiTask.assistant), global);
    expect(
      controller.describeModel(override),
      'Gemini · gemini-flash',
    );
    expect(
      controller.availableModels,
      <AiModelOption>[
        AiModelOption(ref: global),
        AiModelOption(ref: override),
      ],
    );

    expect(await controller.setTaskOverride(AiTask.translator, null), isTrue);
    expect(controller.effectiveModelFor(AiTask.translator), global);
    expect(controller.configuration.taskOverrides, isEmpty);
    expect(await controller.setDefaultModel(null), isTrue);
    expect(controller.effectiveModelFor(AiTask.assistant), isNull);
    expect((await repository.load()).defaultModel, isNull);
  });

  test('rejects model references for unknown providers', () async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final unknown = AiModelRef(providerId: 'missing', modelId: 'model');

    expect(await controller.setDefaultModel(unknown), isFalse);
    expect(controller.operationError, isA<InvalidAiConfigurationException>());
    expect(
      await controller.setTaskOverride(AiTask.assistant, unknown),
      isFalse,
    );
    expect(controller.configuration.defaultModel, isNull);
    expect(controller.configuration.taskOverrides, isEmpty);
    expect(controller.configuration.providers.single.id, provider!.id);
  });

  test('availableModels keeps persisted references before discovery', () async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final global = AiModelRef(providerId: provider!.id, modelId: 'persisted');
    final override = AiModelRef(providerId: provider.id, modelId: 'override');
    await controller.setDefaultModel(global);
    await controller.setTaskOverride(AiTask.editor, override);

    final reloaded = buildController();
    addTearDown(reloaded.dispose);
    await reloaded.load();

    expect(reloaded.discoveredModels, isEmpty);
    expect(reloaded.availableModels, <AiModelOption>[
      AiModelOption(ref: global),
      AiModelOption(ref: override),
    ]);
  });

  test('removing a key deletes its secret and metadata', () async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final key = await controller.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );

    expect(await controller.removeKey(key!.id), isTrue);

    expect(controller.configuration.apiKeys, isEmpty);
    expect(secretStore.keys, isEmpty);
    expect((await repository.load()).apiKeys, isEmpty);
    expect(await controller.removeKey('missing'), isFalse);
  });

  test('removing a provider clears its keys, defaults, and overrides',
      () async {
    final gemini = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final groq = await controller.addProvider(type: AiProviderType.groq);
    final geminiKey = await controller.addKey(
      providerId: gemini!.id,
      secret: 'gemini-secret',
    );
    final groqKey = await controller.addKey(
      providerId: groq!.id,
      secret: 'groq-secret',
    );
    final geminiModel = AiModelRef(providerId: gemini.id, modelId: 'gemini');
    final groqModel = AiModelRef(providerId: groq.id, modelId: 'groq');
    await controller.setDefaultModel(groqModel);
    await controller.setTaskOverride(AiTask.assistant, geminiModel);
    await controller.setTaskOverride(AiTask.translator, groqModel);

    expect(await controller.removeProvider(gemini.id), isTrue);

    expect(
      controller.configuration.providers.map((p) => p.id).toList(),
      <String>[groq.id],
    );
    expect(
      controller.configuration.apiKeys.map((k) => k.id).toList(),
      <String>[groqKey!.id],
    );
    expect(secretStore.keys, <String>{
      AiConfigurationController.apiKeySecretKey(groqKey.id),
    });
    expect(
      secretStore.keys,
      isNot(contains(AiConfigurationController.apiKeySecretKey(geminiKey!.id))),
    );
    expect(controller.configuration.defaultModel, groqModel);
    expect(controller.configuration.taskOverrides, <AiTask, AiModelRef>{
      AiTask.translator: groqModel,
    });

    expect(await controller.removeProvider(groq.id), isTrue);
    expect(controller.configuration, AiConfiguration.empty());
    expect(secretStore.keys, isEmpty);
    expect(controller.discoveredModels, isEmpty);
  });

  test('resetToDefaults deletes secrets and restores empty configuration',
      () async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
    );
    final key = await controller.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );
    await controller.setDefaultModel(
      AiModelRef(providerId: provider.id, modelId: 'model'),
    );

    expect(await controller.resetToDefaults(), isTrue);

    expect(controller.configuration, AiConfiguration.empty());
    expect(secretStore.keys, isEmpty);
    expect(await repository.load(), AiConfiguration.empty());
    expect(key, isNotNull);
  });

  test('disposed controllers ignore further calls and listeners', () async {
    var notified = 0;
    controller.addListener(() => notified++);
    controller.dispose();

    expect(controller.isDisposed, isTrue);
    expect(
      await controller.addProvider(type: AiProviderType.gemini),
      isNull,
    );
    expect(await controller.testKey('key'), isFalse);
    expect(await controller.refreshModels('provider'), isFalse);
    expect(await controller.resetToDefaults(), isFalse);
    expect(notified, 0);
  });
}
