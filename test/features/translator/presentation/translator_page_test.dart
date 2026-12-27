import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_secret_store.dart';
import 'package:universal_document_studio/design_system/design_system.dart';
import 'package:universal_document_studio/features/ai/application/ai_configuration_controller.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider_gateway.dart';
import 'package:universal_document_studio/features/settings/application/settings_controller.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/translator/application/translator_controller.dart';
import 'package:universal_document_studio/features/translator/domain/custom_translation_prompt.dart';
import 'package:universal_document_studio/features/translator/domain/custom_translation_prompt_repository.dart';
import 'package:universal_document_studio/features/translator/domain/translation_engine.dart';
import 'package:universal_document_studio/features/translator/domain/translation_history_entry.dart';
import 'package:universal_document_studio/features/translator/domain/translation_history_repository.dart';
import 'package:universal_document_studio/features/translator/presentation/translator_language_picker.dart';
import 'package:universal_document_studio/features/translator/presentation/translator_page.dart';
import 'package:universal_document_studio/features/translator/presentation/translator_prompt_picker.dart';

final class _NoopGateway implements AiProviderGateway {
  const _NoopGateway();

  @override
  Future<List<AiDiscoveredModel>> discoverModels({
    required AiProvider provider,
    required String apiKey,
  }) async {
    return const <AiDiscoveredModel>[];
  }
}

final class _FakeHistoryRepository implements TranslationHistoryRepository {
  _FakeHistoryRepository(List<TranslationHistoryEntry> initial)
      : entries = List<TranslationHistoryEntry>.of(initial);

  List<TranslationHistoryEntry> entries;
  int saveCalls = 0;

  @override
  Future<List<TranslationHistoryEntry>> load() async {
    return List<TranslationHistoryEntry>.unmodifiable(entries);
  }

  @override
  Future<void> save(List<TranslationHistoryEntry> next) async {
    saveCalls++;
    entries = List<TranslationHistoryEntry>.of(next);
  }
}

final class _FakePromptRepository implements CustomTranslationPromptRepository {
  _FakePromptRepository(List<CustomTranslationPrompt> initial)
      : prompts = List<CustomTranslationPrompt>.of(initial);

  List<CustomTranslationPrompt> prompts;
  int saveCalls = 0;

  @override
  Future<List<CustomTranslationPrompt>> load() async {
    return List<CustomTranslationPrompt>.unmodifiable(prompts);
  }

  @override
  Future<void> save(List<CustomTranslationPrompt> next) async {
    saveCalls++;
    prompts = List<CustomTranslationPrompt>.of(next);
  }
}

final class _FakeEngine implements TranslationEngine {
  _FakeEngine(this.handler);

  Future<TranslationEngineResult> Function(TranslationEngineRequest request)
      handler;
  final List<TranslationEngineRequest> requests = <TranslationEngineRequest>[];

  @override
  Future<TranslationEngineResult> translate(
    TranslationEngineRequest request,
  ) {
    requests.add(request);
    return handler(request);
  }
}

final class _PageFixture {
  _PageFixture({
    required this.settingsController,
    required this.aiController,
    required this.translatorController,
    required this.historyRepository,
    required this.promptRepository,
    required this.engine,
  });

  final SettingsController settingsController;
  final AiConfigurationController aiController;
  final TranslatorController translatorController;
  final _FakeHistoryRepository historyRepository;
  final _FakePromptRepository promptRepository;
  final _FakeEngine engine;
}

TranslationHistoryEntry _historyEntry({
  String id = 'h1',
  String sourceCode = 'auto',
  String targetCode = 'my',
  String sourceText = 'Hello',
  String translatedText = 'မင်္ဂလာပါ',
}) {
  return TranslationHistoryEntry(
    id: id,
    sourceText: sourceText,
    translatedText: translatedText,
    sourceLanguageCode: sourceCode,
    targetLanguageCode: targetCode,
    promptLabel: 'Natural',
    promptInstruction: 'Translate naturally.',
    engineLabel: 'Test Model',
    createdAt: DateTime.utc(2026, 12, 27, 12),
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  Future<_PageFixture> pumpTranslatorPage(
    WidgetTester tester, {
    List<TranslationHistoryEntry> history = const <TranslationHistoryEntry>[],
    List<CustomTranslationPrompt> prompts = const <CustomTranslationPrompt>[],
    Future<TranslationEngineResult> Function(TranslationEngineRequest)?
        onTranslate,
    int? inputLimit,
    VoidCallback? onOpenSettings,
  }) async {
    tester.view.physicalSize = const Size(480, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final settingsController = SettingsController(
      KeyValueSettingsRepository(InMemoryKeyValueStore()),
    );
    await settingsController.load();
    if (inputLimit != null) {
      await settingsController.setTranslatorInputLimit(inputLimit);
    }
    final aiController = AiConfigurationController(
      repository: KeyValueAiConfigurationRepository(InMemoryKeyValueStore()),
      secretStore: InMemorySecretStore(),
      providerGateway: const _NoopGateway(),
    );
    await aiController.load();
    final historyRepository = _FakeHistoryRepository(history);
    final promptRepository = _FakePromptRepository(prompts);
    final engine = _FakeEngine(
      onTranslate ??
          (request) async => TranslationEngineResult(
                translatedText: 'Translated: ${request.text}',
                engineLabel: 'Test Model',
              ),
    );
    final translatorController = TranslatorController(
      historyRepository: historyRepository,
      promptRepository: promptRepository,
      engine: engine,
      inputLimitProvider: () =>
          settingsController.settings.translatorInputLimit,
      clock: () => DateTime.utc(2026, 12, 27, 12),
    );
    await translatorController.load();
    addTearDown(() {
      translatorController.dispose();
      settingsController.dispose();
      aiController.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: NexorTheme.light(),
        home: Scaffold(
          appBar: AppBar(title: const Text('Translator')),
          body: TranslatorPage(
            controller: translatorController,
            aiController: aiController,
            settingsController: settingsController,
            onOpenSettings: onOpenSettings ?? () {},
          ),
        ),
      ),
    );
    await _settle(tester);
    return _PageFixture(
      settingsController: settingsController,
      aiController: aiController,
      translatorController: translatorController,
      historyRepository: historyRepository,
      promptRepository: promptRepository,
      engine: engine,
    );
  }

  Finder pageScrollable() {
    return find
        .descendant(
          of: find.byType(TranslatorPage),
          matching: find.byType(Scrollable),
        )
        .first;
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      250,
      scrollable: pageScrollable(),
    );
    await _settle(tester);
  }

  testWidgets(
      'shows setup guidance, blocks over-limit and blank input, and opens '
      'settings', (tester) async {
    var openedSettings = false;
    final fixture = await pumpTranslatorPage(
      tester,
      inputLimit: 100,
      onOpenSettings: () => openedSettings = true,
    );

    expect(find.byKey(TranslatorPage.aiSetupCardKey), findsOneWidget);
    expect(
      find.textContaining('No translation model is configured'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(TranslatorPage.openSettingsButtonKey));
    await _settle(tester);
    expect(openedSettings, isTrue);

    await tester.enterText(
      find.byKey(TranslatorPage.textFieldKey),
      'a' * 101,
    );
    await _settle(tester);
    expect(find.text('101 / 100 characters'), findsOneWidget);
    expect(find.text('Over limit'), findsOneWidget);

    await tester.tap(find.byKey(TranslatorPage.translateButtonKey));
    await _settle(tester);
    expect(find.byKey(TranslatorPage.errorCardKey), findsOneWidget);
    expect(find.textContaining('limit is 100'), findsOneWidget);
    expect(fixture.engine.requests, isEmpty);
    expect(fixture.historyRepository.entries, isEmpty);

    await tester.enterText(find.byKey(TranslatorPage.textFieldKey), '');
    await _settle(tester);
    await tester.tap(find.byKey(TranslatorPage.translateButtonKey));
    await _settle(tester);
    expect(find.text('Enter text to translate.'), findsOneWidget);
    expect(fixture.engine.requests, isEmpty);
  });

  testWidgets('translates, copies the result, saves history, and retries',
      (tester) async {
    final clipboardCalls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method.startsWith('Clipboard.')) {
          clipboardCalls.add(call);
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });
    final fixture = await pumpTranslatorPage(
      tester,
      onTranslate: (request) async => TranslationEngineResult(
        translatedText: 'Translated: ${request.text}',
        engineLabel: 'Test Model',
      ),
    );

    await tester.enterText(find.byKey(TranslatorPage.textFieldKey), 'Hello');
    await _settle(tester);
    await tester.tap(find.byKey(TranslatorPage.translateButtonKey));
    await _settle(tester);

    expect(find.byKey(TranslatorPage.resultCardKey), findsOneWidget);
    expect(find.byKey(TranslatorPage.resultTextKey), findsOneWidget);
    expect(fixture.engine.requests, hasLength(1));
    expect(fixture.engine.requests.single.text, 'Hello');
    expect(fixture.historyRepository.entries, hasLength(1));
    final saved = fixture.historyRepository.entries.single;
    expect(saved.sourceText, 'Hello');
    expect(saved.translatedText, 'Translated: Hello');
    expect(saved.sourceLanguageCode, 'auto');
    expect(saved.targetLanguageCode, 'en');
    expect(fixture.translatorController.currentResult, saved);

    await tester.ensureVisible(
      find.byKey(TranslatorPage.copyResultButtonKey),
    );
    await _settle(tester);
    await tester.tap(find.byKey(TranslatorPage.copyResultButtonKey));
    await _settle(tester);
    final setDataCalls = clipboardCalls
        .where((call) => call.method == 'Clipboard.setData')
        .toList();
    expect(setDataCalls, hasLength(1));
    expect(
      setDataCalls.single.arguments.toString(),
      contains('Translated: Hello'),
    );
    expect(find.text('Copied to clipboard'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(TranslatorPage.resultRetryButtonKey),
    );
    await _settle(tester);
    await tester.tap(find.byKey(TranslatorPage.resultRetryButtonKey));
    await _settle(tester);
    expect(fixture.engine.requests, hasLength(2));
    expect(fixture.historyRepository.entries, hasLength(2));
    expect(fixture.translatorController.history, hasLength(2));

    final latestId = fixture.historyRepository.entries.first.id;
    await scrollTo(
      tester,
      find.byKey(TranslatorPage.historyEntryKey(latestId)),
    );
    expect(find.byKey(TranslatorPage.historyListKey), findsOneWidget);
    expect(
      find.byKey(TranslatorPage.historyCopyKey(latestId)),
      findsOneWidget,
    );
    await tester.tap(find.byKey(TranslatorPage.historyRetryKey(latestId)));
    await _settle(tester);
    expect(fixture.engine.requests, hasLength(3));
    expect(fixture.historyRepository.entries, hasLength(3));
  });

  testWidgets('searches languages, shows recent/frequent sections, and swaps',
      (tester) async {
    final fixture = await pumpTranslatorPage(
      tester,
      history: <TranslationHistoryEntry>[_historyEntry()],
    );

    await tester.tap(find.byKey(TranslatorPage.sourceLanguageButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Source language'), findsOneWidget);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Frequently used'), findsOneWidget);
    expect(
      find.byKey(TranslatorLanguagePickerKeys.optionKey('auto')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(TranslatorLanguagePickerKeys.searchFieldKey),
      'burm',
    );
    await _settle(tester);
    expect(
      find.byKey(TranslatorLanguagePickerKeys.optionKey('my')),
      findsOneWidget,
    );
    expect(
      find.byKey(TranslatorLanguagePickerKeys.optionKey('en')),
      findsNothing,
    );
    await tester.tap(
      find.byKey(TranslatorLanguagePickerKeys.optionKey('my')),
    );
    await tester.pumpAndSettle();
    expect(fixture.translatorController.sourceLanguageCode, 'my');

    await tester.tap(find.byKey(TranslatorPage.targetLanguageButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Target language'), findsOneWidget);
    await tester.enterText(
      find.byKey(TranslatorLanguagePickerKeys.searchFieldKey),
      'jap',
    );
    await _settle(tester);
    await tester.tap(
      find.byKey(TranslatorLanguagePickerKeys.optionKey('ja')),
    );
    await tester.pumpAndSettle();
    expect(fixture.translatorController.targetLanguageCode, 'ja');

    await tester.tap(find.byKey(TranslatorPage.swapLanguagesButtonKey));
    await _settle(tester);
    expect(fixture.translatorController.sourceLanguageCode, 'ja');
    expect(fixture.translatorController.targetLanguageCode, 'my');
  });

  testWidgets('shows categorized prompt styles and adds/selects custom prompts',
      (tester) async {
    final fixture = await pumpTranslatorPage(tester);

    await tester.tap(find.byKey(TranslatorPage.promptStyleButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Translation style'), findsOneWidget);
    expect(find.text('General'), findsOneWidget);
    expect(find.text('Business'), findsWidgets);
    await tester.tap(
      find.byKey(TranslatorPromptPickerKeys.builtInStyleKey('business')),
    );
    await tester.pumpAndSettle();
    expect(fixture.translatorController.selectedPromptStyleId, 'business');
    expect(fixture.translatorController.activePromptLabel, 'Business');

    await tester.tap(find.byKey(TranslatorPage.promptStyleButtonKey));
    await tester.pumpAndSettle();
    final sheetScrollable = find
        .descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(TranslatorPromptPickerKeys.addCustomPromptKey),
      300,
      scrollable: sheetScrollable,
    );
    await _settle(tester);
    await tester.tap(
      find.byKey(TranslatorPromptPickerKeys.addCustomPromptKey),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(TranslatorPromptPickerKeys.customLabelFieldKey),
      'Formal letter',
    );
    await tester.enterText(
      find.byKey(TranslatorPromptPickerKeys.customInstructionFieldKey),
      'Use a formal letter style.',
    );
    await tester.tap(
      find.byKey(TranslatorPromptPickerKeys.customSaveKey),
    );
    await tester.pumpAndSettle();

    expect(fixture.promptRepository.prompts, hasLength(1));
    final custom = fixture.promptRepository.prompts.single;
    expect(custom.label, 'Formal letter');
    final customTile =
        find.byKey(TranslatorPromptPickerKeys.customPromptKey(custom.id));
    await tester.scrollUntilVisible(
      customTile,
      200,
      scrollable: sheetScrollable,
    );
    await _settle(tester);
    await tester.tap(customTile);
    await tester.pumpAndSettle();
    expect(fixture.translatorController.isUsingCustomPrompt, isTrue);
    expect(
      fixture.translatorController.selectedCustomPromptId,
      custom.id,
    );
    expect(fixture.translatorController.activePromptLabel, 'Formal letter');
    expect(fixture.translatorController.activePromptCategoryLabel, 'Custom');
  });
}
