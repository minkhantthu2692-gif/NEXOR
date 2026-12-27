import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_secret_store.dart';
import 'package:universal_document_studio/design_system/design_system.dart';
import 'package:universal_document_studio/features/ai/application/ai_configuration_controller.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration_exceptions.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration_repository.dart';
import 'package:universal_document_studio/features/ai/domain/ai_model.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider_gateway.dart';
import 'package:universal_document_studio/features/ai/domain/ai_task.dart';
import 'package:universal_document_studio/features/ai/presentation/ai_settings_section.dart';

final class _FakeGateway implements AiProviderGateway {
  List<AiDiscoveredModel> models = <AiDiscoveredModel>[
    AiDiscoveredModel(modelId: 'gemini-pro', displayName: 'Gemini Pro'),
    AiDiscoveredModel(modelId: 'gemini-flash', displayName: 'Gemini Flash'),
  ];
  int calls = 0;
  AiProviderException? error;

  @override
  Future<List<AiDiscoveredModel>> discoverModels({
    required AiProvider provider,
    required String apiKey,
  }) async {
    calls++;
    final currentError = error;
    if (currentError != null) {
      throw currentError;
    }
    return models;
  }
}

final class _FlakyRepository implements AiConfigurationRepository {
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

void main() {
  late InMemoryKeyValueStore keyValueStore;
  late InMemorySecretStore secretStore;
  late _FakeGateway gateway;
  late AiConfigurationController controller;

  Future<void> pumpSection(
    WidgetTester tester,
    AiConfigurationController value, {
    ThemeData? theme,
    Size size = const Size(600, 1400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? NexorTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(NexorSpacing.lg),
            child: AiSettingsSection(controller: value),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openProviderMenu(
    WidgetTester tester,
    String providerId,
  ) async {
    final menuButton = find.byKey(
      AiSettingsSection.providerMenuButtonKey(providerId),
    );
    await tester.ensureVisible(menuButton);
    await tester.pumpAndSettle();
    await tester.tap(menuButton);
    await tester.pumpAndSettle();
  }

  setUp(() async {
    keyValueStore = InMemoryKeyValueStore();
    secretStore = InMemorySecretStore();
    gateway = _FakeGateway();
    controller = AiConfigurationController(
      repository: KeyValueAiConfigurationRepository(keyValueStore),
      secretStore: secretStore,
      providerGateway: gateway,
      clock: () => DateTime.utc(2026, 12, 27, 10, 30),
    );
    await controller.load();
  });

  tearDown(() {
    controller.dispose();
  });

  testWidgets('adds a provider and masks new API keys', (tester) async {
    await pumpSection(tester, controller);

    expect(find.text('No AI providers configured yet.'), findsOneWidget);
    await tester.tap(find.byKey(AiSettingsSection.addProviderButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Add AI provider'), findsOneWidget);

    await tester.enterText(
      find.byKey(AiSettingsSection.providerLabelFieldKey),
      'Work Gemini',
    );
    await tester.tap(find.byKey(AiSettingsSection.providerSaveButtonKey));
    await tester.pumpAndSettle();

    final provider = controller.configuration.providers.single;
    expect(provider.label, 'Work Gemini');
    expect(provider.type, AiProviderType.gemini);
    expect(find.text('Work Gemini'), findsOneWidget);

    await tester.tap(
      find.byKey(AiSettingsSection.addKeyButtonKey(provider.id)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add key for Work Gemini'), findsOneWidget);

    await tester.tap(find.byKey(AiSettingsSection.keySaveButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Enter an API key'), findsOneWidget);

    await tester.enterText(
      find.byKey(AiSettingsSection.keyLabelFieldKey),
      'Primary',
    );
    await tester.enterText(
      find.byKey(AiSettingsSection.keySecretFieldKey),
      'top-secret',
    );
    final secretField = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(AiSettingsSection.keySecretFieldKey),
        matching: find.byType(TextField),
      ),
    );
    expect(secretField.obscureText, isTrue);

    await tester.tap(find.byKey(AiSettingsSection.keySaveButtonKey));
    await tester.pumpAndSettle();

    final key = controller.configuration.apiKeys.single;
    expect(find.text('Primary'), findsOneWidget);
    expect(find.text('Not tested'), findsOneWidget);
    expect(find.text('top-secret'), findsNothing);
    expect(
      await secretStore.read(
        AiConfigurationController.apiKeySecretKey(key.id),
      ),
      'top-secret',
    );
    final raw = await keyValueStore.read(
      KeyValueAiConfigurationRepository.defaultStorageKey,
    );
    expect(raw, isNot(contains('top-secret')));
  });

  testWidgets(
      'tests a key, discovers models, sets a global default, and '
      'overrides a task', (tester) async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
      label: 'Gemini',
    );
    final key = await controller.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );
    await pumpSection(tester, controller);

    await tester.tap(
      find.byKey(AiSettingsSection.testKeyButtonKey(key!.id)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Healthy'), findsOneWidget);
    expect(find.textContaining('last checked'), findsOneWidget);

    gateway.calls = 0;
    await openProviderMenu(tester, provider.id);
    await tester.tap(
      find.byKey(AiSettingsSection.refreshModelsButtonKey(provider.id)),
    );
    await tester.pumpAndSettle();
    expect(gateway.calls, 1);

    await tester.tap(find.byKey(AiSettingsSection.globalModelButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Global default model'), findsWidgets);
    expect(find.text('Gemini Pro'), findsOneWidget);
    expect(find.text('Gemini Flash'), findsOneWidget);
    await tester.tap(
      find.byKey(
        AiSettingsSection.modelOptionKey(
          AiModelRef(providerId: provider.id, modelId: 'gemini-pro'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      controller.configuration.defaultModel,
      AiModelRef(providerId: provider.id, modelId: 'gemini-pro'),
    );
    expect(
      find.text('Uses global default (Gemini · gemini-pro)'),
      findsNWidgets(3),
    );

    await tester.tap(
      find.byKey(AiSettingsSection.taskOverrideButtonKey(AiTask.assistant)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(
        AiSettingsSection.modelOptionKey(
          AiModelRef(providerId: provider.id, modelId: 'gemini-flash'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      controller.effectiveModelFor(AiTask.assistant),
      AiModelRef(providerId: provider.id, modelId: 'gemini-flash'),
    );
    expect(
      controller.effectiveModelFor(AiTask.translator),
      AiModelRef(providerId: provider.id, modelId: 'gemini-pro'),
    );
    expect(
      find.text('Override: Gemini · gemini-flash'),
      findsOneWidget,
    );
    expect(
      find.text('Uses global default (Gemini · gemini-pro)'),
      findsNWidgets(2),
    );

    await tester.tap(
      find.byKey(AiSettingsSection.taskOverrideButtonKey(AiTask.assistant)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AiSettingsSection.useGlobalDefaultOptionKey));
    await tester.pumpAndSettle();

    expect(controller.configuration.taskOverrides, isEmpty);
    expect(
      find.text('Uses global default (Gemini · gemini-pro)'),
      findsNWidgets(3),
    );
  });

  testWidgets('shows loading errors and recovers through retry or reset',
      (tester) async {
    final repository = _FlakyRepository();
    final failingController = AiConfigurationController(
      repository: repository,
      secretStore: secretStore,
      providerGateway: gateway,
    );
    addTearDown(failingController.dispose);
    await failingController.load();

    await pumpSection(tester, failingController);

    expect(find.text("Couldn't load AI settings"), findsOneWidget);
    expect(find.textContaining('appears to be damaged'), findsOneWidget);

    repository.failLoad = false;
    await tester.tap(find.byKey(AiSettingsSection.retryButtonKey));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load AI settings"), findsNothing);
    expect(find.text('No AI providers configured yet.'), findsOneWidget);

    repository.failLoad = true;
    await failingController.load();
    await tester.pumpAndSettle();
    expect(find.byKey(AiSettingsSection.resetButtonKey), findsOneWidget);

    await tester.tap(find.byKey(AiSettingsSection.resetButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('No AI providers configured yet.'), findsOneWidget);
    expect(failingController.configuration, AiConfiguration.empty());
  });

  testWidgets('requires confirmation before removing a provider and its keys',
      (tester) async {
    final provider = await controller.addProvider(
      type: AiProviderType.groq,
      label: 'Groq',
    );
    await controller.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );
    await pumpSection(tester, controller);

    await openProviderMenu(tester, provider.id);
    await tester.tap(
      find.byKey(AiSettingsSection.removeProviderButtonKey(provider.id)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Remove provider?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(controller.configuration.providers, hasLength(1));

    await openProviderMenu(tester, provider.id);
    await tester.tap(
      find.byKey(AiSettingsSection.removeProviderButtonKey(provider.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(controller.configuration, AiConfiguration.empty());
    expect(secretStore.keys, isEmpty);
    expect(find.text('No AI providers configured yet.'), findsOneWidget);
  });

  testWidgets('adds a custom OpenAI-compatible provider from the type picker',
      (tester) async {
    await pumpSection(tester, controller);

    await tester.tap(find.byKey(AiSettingsSection.addProviderButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Choose a provider to connect.'), findsOneWidget);
    expect(find.text('Gemini'), findsOneWidget);

    await tester.tap(
      find.byKey(
        AiSettingsSection.providerTypeOptionKey(
          AiProviderType.openAiCompatible,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(AiSettingsSection.providerBaseUrlFieldKey),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(AiSettingsSection.providerLabelFieldKey),
      'Local Models',
    );
    await tester.tap(find.byKey(AiSettingsSection.providerSaveButtonKey));
    await tester.pumpAndSettle();

    expect(controller.configuration.providers, isEmpty);
    expect(find.textContaining('Base URL is required'), findsOneWidget);

    await tester.enterText(
      find.byKey(AiSettingsSection.providerBaseUrlFieldKey),
      'https://api.example.com/v1/',
    );
    await tester.tap(find.byKey(AiSettingsSection.providerSaveButtonKey));
    await tester.pumpAndSettle();

    final provider = controller.configuration.providers.single;
    expect(provider.type, AiProviderType.openAiCompatible);
    expect(provider.label, 'Local Models');
    expect(provider.baseUrl, 'https://api.example.com/v1');
    expect(find.text('Local Models'), findsOneWidget);
    expect(
      find.textContaining('https://api.example.com/v1'),
      findsOneWidget,
    );
  });

  testWidgets('shows provider status badges through key health states',
      (tester) async {
    final provider = await controller.addProvider(
      type: AiProviderType.groq,
      label: 'Groq',
    );
    await pumpSection(tester, controller);
    expect(find.text('Not configured'), findsOneWidget);

    final key = await controller.addKey(
      providerId: provider!.id,
      secret: 'secret',
    );
    await tester.pumpAndSettle();
    expect(find.text('Untested'), findsOneWidget);
    expect(find.text('Not tested'), findsOneWidget);

    gateway.error = const AiProviderException(
      AiProviderErrorKind.unauthorized,
      statusCode: 401,
    );
    await tester.tap(find.byKey(AiSettingsSection.testKeyButtonKey(key!.id)));
    await tester.pumpAndSettle();
    expect(find.text('Needs attention'), findsOneWidget);
    expect(find.textContaining('Check failed'), findsOneWidget);
    expect(find.byKey(AiSettingsSection.operationErrorKey), findsOneWidget);

    gateway.error = null;
    await tester.tap(find.byKey(AiSettingsSection.testKeyButtonKey(key.id)));
    await tester.pumpAndSettle();
    expect(find.text('Active'), findsOneWidget);
    expect(find.textContaining('Healthy'), findsOneWidget);
    expect(find.byKey(AiSettingsSection.operationErrorKey), findsNothing);
  });

  testWidgets('collapses overrides and searches models in the model picker',
      (tester) async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
      label: 'Gemini',
    );
    await controller.addKey(providerId: provider!.id, secret: 'secret');
    await controller.refreshModels(provider.id);
    await pumpSection(tester, controller);

    expect(
      find.byKey(AiSettingsSection.taskOverrideButtonKey(AiTask.assistant)),
      findsOneWidget,
    );
    await tester.tap(find.byKey(AiSettingsSection.overridesToggleKey));
    await tester.pumpAndSettle();
    expect(
      find.byKey(AiSettingsSection.taskOverrideButtonKey(AiTask.assistant)),
      findsNothing,
    );
    expect(
      find.byKey(AiSettingsSection.addTaskOverrideButtonKey),
      findsNothing,
    );

    await tester.tap(find.byKey(AiSettingsSection.overridesToggleKey));
    await tester.pumpAndSettle();
    expect(
      find.byKey(AiSettingsSection.taskOverrideButtonKey(AiTask.assistant)),
      findsOneWidget,
    );

    await tester.ensureVisible(
      find.byKey(AiSettingsSection.globalModelButtonKey),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AiSettingsSection.globalModelButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(AiSettingsSection.modelSearchFieldKey), findsOneWidget);
    expect(find.text('Gemini Pro'), findsOneWidget);
    expect(find.text('Gemini Flash'), findsOneWidget);

    await tester.enterText(
      find.byKey(AiSettingsSection.modelSearchFieldKey),
      'flash',
    );
    await tester.pumpAndSettle();
    expect(find.text('Gemini Flash'), findsOneWidget);
    expect(find.text('Gemini Pro'), findsNothing);

    await tester.enterText(
      find.byKey(AiSettingsSection.modelSearchFieldKey),
      'missing',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('No models match'), findsOneWidget);
    expect(
      find.byKey(
        AiSettingsSection.modelOptionKey(
          AiModelRef(providerId: provider.id, modelId: 'gemini-pro'),
        ),
      ),
      findsNothing,
    );

    await tester.tap(find.byKey(AiSettingsSection.modelSearchClearKey));
    await tester.pumpAndSettle();
    expect(find.text('Gemini Pro'), findsOneWidget);
    expect(find.text('Gemini Flash'), findsOneWidget);

    await tester.enterText(
      find.byKey(AiSettingsSection.modelSearchFieldKey),
      'gemini',
    );
    await tester.pumpAndSettle();
    expect(find.text('Gemini Pro'), findsOneWidget);
    expect(find.text('Gemini Flash'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('adds an override from the task picker and removes it directly',
      (tester) async {
    final provider = await controller.addProvider(
      type: AiProviderType.gemini,
      label: 'Gemini',
    );
    await controller.addKey(providerId: provider!.id, secret: 'secret');
    await controller.refreshModels(provider.id);
    await pumpSection(tester, controller);

    final addOverrideButton = find.byKey(
      AiSettingsSection.addTaskOverrideButtonKey,
    );
    await tester.ensureVisible(addOverrideButton);
    await tester.pumpAndSettle();
    await tester.tap(addOverrideButton);
    await tester.pumpAndSettle();
    expect(find.text('Add model override'), findsWidgets);
    expect(
      find.text('Choose which task should use a specific model.'),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(AiSettingsSection.overrideTaskOptionKey(AiTask.translator)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Translator model'), findsOneWidget);

    final flashRef = AiModelRef(
      providerId: provider.id,
      modelId: 'gemini-flash',
    );
    await tester.tap(
      find.byKey(AiSettingsSection.modelOptionKey(flashRef)),
    );
    await tester.pumpAndSettle();

    expect(
      controller.configuration.taskOverrides[AiTask.translator],
      flashRef,
    );
    expect(find.text('Override: Gemini · gemini-flash'), findsOneWidget);

    final removeButton = find.byKey(
      AiSettingsSection.removeTaskOverrideButtonKey(AiTask.translator),
    );
    expect(removeButton, findsOneWidget);
    await tester.ensureVisible(removeButton);
    await tester.pumpAndSettle();
    await tester.tap(removeButton);
    await tester.pumpAndSettle();

    expect(controller.configuration.taskOverrides, isEmpty);
    expect(find.text('Uses global default (not set)'), findsNWidgets(3));
    expect(removeButton, findsNothing);
  });

  testWidgets('renders the AI section in dark theme on a compact viewport',
      (tester) async {
    final provider = await controller.addProvider(
      type: AiProviderType.openAiCompatible,
      label: 'Local Models',
      baseUrl: 'https://api.example.com/v1',
    );
    final key = await controller.addKey(
      providerId: provider!.id,
      label: 'Primary',
      secret: 'secret',
    );
    await controller.testKey(key!.id);
    await controller.refreshModels(provider.id);
    await controller.setDefaultModel(
      AiModelRef(providerId: provider.id, modelId: 'gemini-pro'),
    );

    await pumpSection(
      tester,
      controller,
      theme: NexorTheme.dark(),
      size: const Size(390, 900),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('AI Configuration'), findsOneWidget);
    expect(find.text('Providers'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Primary'), findsOneWidget);

    await tester
        .ensureVisible(find.byKey(AiSettingsSection.overridesToggleKey));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Override Models'), findsOneWidget);

    final theme = Theme.of(
      tester.element(find.byKey(AiSettingsSection.heroKey)),
    );
    expect(theme.brightness, Brightness.dark);
  });
}
