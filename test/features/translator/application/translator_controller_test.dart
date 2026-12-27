import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/translator/application/translator_controller.dart';
import 'package:universal_document_studio/features/translator/domain/custom_translation_prompt.dart';
import 'package:universal_document_studio/features/translator/domain/custom_translation_prompt_repository.dart';
import 'package:universal_document_studio/features/translator/domain/translation_engine.dart';
import 'package:universal_document_studio/features/translator/domain/translation_history_entry.dart';
import 'package:universal_document_studio/features/translator/domain/translation_history_repository.dart';
import 'package:universal_document_studio/features/translator/domain/translation_prompt_style.dart';
import 'package:universal_document_studio/features/translator/domain/translator_exceptions.dart';

final class _FakeHistoryRepository implements TranslationHistoryRepository {
  _FakeHistoryRepository({
    List<TranslationHistoryEntry> initial = const <TranslationHistoryEntry>[],
    this.loadError,
  }) : entries = List<TranslationHistoryEntry>.of(initial);

  List<TranslationHistoryEntry> entries;
  Object? loadError;
  bool failSave = false;
  int saveCalls = 0;

  @override
  Future<List<TranslationHistoryEntry>> load() async {
    final error = loadError;
    if (error != null) {
      throw error;
    }
    return List<TranslationHistoryEntry>.unmodifiable(entries);
  }

  @override
  Future<void> save(List<TranslationHistoryEntry> next) async {
    saveCalls++;
    if (failSave) {
      throw const TranslatorOperationException('write failed');
    }
    entries = List<TranslationHistoryEntry>.of(next);
  }
}

final class _FakePromptRepository implements CustomTranslationPromptRepository {
  _FakePromptRepository({
    List<CustomTranslationPrompt> initial = const <CustomTranslationPrompt>[],
  }) : prompts = List<CustomTranslationPrompt>.of(initial);

  List<CustomTranslationPrompt> prompts;
  bool failSave = false;
  int saveCalls = 0;

  @override
  Future<List<CustomTranslationPrompt>> load() async {
    return List<CustomTranslationPrompt>.unmodifiable(prompts);
  }

  @override
  Future<void> save(List<CustomTranslationPrompt> next) async {
    saveCalls++;
    if (failSave) {
      throw const TranslatorOperationException('write failed');
    }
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

TranslationHistoryEntry _entry(
  String id, {
  String sourceCode = 'auto',
  String targetCode = 'my',
  String sourceText = 'Hello',
  String translatedText = 'မင်္ဂလာပါ',
  String promptLabel = 'Natural',
  String promptInstruction = 'Translate naturally.',
}) {
  return TranslationHistoryEntry(
    id: id,
    sourceText: sourceText,
    translatedText: translatedText,
    sourceLanguageCode: sourceCode,
    targetLanguageCode: targetCode,
    promptLabel: promptLabel,
    promptInstruction: promptInstruction,
    engineLabel: 'Model A',
    createdAt: DateTime.utc(2026, 12, 27, 12),
  );
}

void main() {
  TranslatorController makeController({
    required _FakeHistoryRepository history,
    required _FakePromptRepository prompts,
    required TranslationEngine engine,
    int Function()? inputLimit,
  }) {
    var id = 0;
    return TranslatorController(
      historyRepository: history,
      promptRepository: prompts,
      engine: engine,
      inputLimitProvider: inputLimit ?? () => 6000,
      clock: () => DateTime.utc(2026, 12, 27, 12),
      idGenerator: (prefix) => '$prefix-${++id}',
    );
  }

  test('loads history and custom prompts with safe defaults', () async {
    final entry = _entry('h1');
    final prompt = CustomTranslationPrompt(
      id: 'p1',
      label: 'Formal',
      instruction: 'Use a formal style.',
      createdAt: DateTime.utc(2026, 12, 27, 10),
    );
    final history = _FakeHistoryRepository(
      initial: <TranslationHistoryEntry>[entry],
    );
    final prompts = _FakePromptRepository(
      initial: <CustomTranslationPrompt>[prompt],
    );
    final controller = makeController(
      history: history,
      prompts: prompts,
      engine: _FakeEngine((request) async => throw StateError('unused')),
    );

    await controller.load();

    expect(controller.status, TranslatorStatus.ready);
    expect(controller.history, <TranslationHistoryEntry>[entry]);
    expect(controller.customPrompts, <CustomTranslationPrompt>[prompt]);
    expect(controller.sourceLanguageCode, 'auto');
    expect(controller.targetLanguageCode, 'en');
    expect(controller.selectedPromptStyleId, 'natural');
    expect(controller.activePromptLabel, 'Natural');
    expect(controller.isUsingCustomPrompt, isFalse);
    expect(controller.inputLimit, 6000);
  });

  test('stores typed load failures', () async {
    final controller = makeController(
      history: _FakeHistoryRepository(
        loadError: const InvalidTranslationDataException('bad'),
      ),
      prompts: _FakePromptRepository(),
      engine: _FakeEngine((request) async => throw StateError('unused')),
    );

    await controller.load();

    expect(controller.status, TranslatorStatus.error);
    expect(controller.loadError, isA<InvalidTranslationDataException>());
  });

  test('derives recent and frequent languages from local history', () async {
    final history = _FakeHistoryRepository(
      initial: <TranslationHistoryEntry>[
        _entry('e1', sourceCode: 'en', targetCode: 'my'),
        _entry('e2', sourceCode: 'auto', targetCode: 'fr'),
        _entry('e3', sourceCode: 'auto', targetCode: 'my'),
        _entry('e4', sourceCode: 'en', targetCode: 'my'),
      ],
    );
    final controller = makeController(
      history: history,
      prompts: _FakePromptRepository(),
      engine: _FakeEngine((request) async => throw StateError('unused')),
    );
    await controller.load();

    expect(
      controller.recentLanguages().map((language) => language.code).toList(),
      <String>['my', 'en', 'fr'],
    );
    expect(
      controller
          .recentLanguages(limit: 2)
          .map((language) => language.code)
          .toList(),
      <String>['my', 'en'],
    );
    expect(
      controller.frequentLanguages().map((language) => language.code).toList(),
      <String>['my', 'en', 'fr'],
    );
    expect(
      controller
          .frequentLanguages(limit: 1)
          .map((language) => language.code)
          .toList(),
      <String>['my'],
    );
  });

  test('enforces blank input and the input limit before calling the engine',
      () async {
    final history = _FakeHistoryRepository();
    final engine = _FakeEngine(
      (request) async => TranslationEngineResult(
        translatedText: 'Result',
        engineLabel: 'Model A',
      ),
    );
    var limit = 10;
    final controller = makeController(
      history: history,
      prompts: _FakePromptRepository(),
      engine: engine,
      inputLimit: () => limit,
    );
    await controller.load();

    expect(await controller.translate('   '), isFalse);
    expect(controller.errorMessage, 'Enter text to translate.');
    expect(await controller.translate('12345678901'), isFalse);
    expect(controller.errorMessage, contains('limit is 10'));
    expect(controller.currentResult, isNull);
    expect(engine.requests, isEmpty);
    expect(history.saveCalls, 0);

    limit = 20;
    expect(await controller.translate('Hello'), isTrue);
    expect(engine.requests, hasLength(1));
    expect(controller.history, hasLength(1));
  });

  test(
      'translates with selected languages and prompt style, then saves history',
      () async {
    final history = _FakeHistoryRepository();
    final engine = _FakeEngine(
      (request) async => TranslationEngineResult(
        translatedText: 'မင်္ဂလာပါ',
        engineLabel: 'Model A',
      ),
    );
    final controller = makeController(
      history: history,
      prompts: _FakePromptRepository(),
      engine: engine,
    );
    await controller.load();

    expect(controller.setSourceLanguageCode('en'), isTrue);
    expect(controller.setSourceLanguageCode('unknown'), isFalse);
    expect(controller.setTargetLanguageCode('my'), isTrue);
    expect(controller.setTargetLanguageCode('auto'), isFalse);
    expect(controller.selectBuiltInPromptStyle('business'), isTrue);
    expect(controller.selectBuiltInPromptStyle('missing'), isFalse);

    final ok = await controller.translate('  Hello  ');

    expect(ok, isTrue);
    expect(engine.requests, hasLength(1));
    final request = engine.requests.single;
    expect(request.text, 'Hello');
    expect(request.sourceLanguageName, 'English');
    expect(request.targetLanguageName, 'Burmese');
    expect(
      request.promptInstruction,
      TranslationPromptStyle.byId('business')!.instruction,
    );
    expect(controller.errorMessage, isNull);
    expect(history.saveCalls, 1);
    expect(controller.history, hasLength(1));
    final saved = controller.history.single;
    expect(saved.sourceText, 'Hello');
    expect(saved.translatedText, 'မင်္ဂလာပါ');
    expect(saved.sourceLanguageCode, 'en');
    expect(saved.targetLanguageCode, 'my');
    expect(saved.promptLabel, 'Business');
    expect(saved.promptInstruction, request.promptInstruction);
    expect(saved.engineLabel, 'Model A');
    expect(controller.currentResult, saved);
  });

  test('uses auto-detect source and supports retry after an engine failure',
      () async {
    final history = _FakeHistoryRepository();
    final engine = _FakeEngine(
      (request) async => throw const TranslationEngineException(
        TranslationEngineErrorKind.network,
        'Could not reach the provider.',
      ),
    );
    final controller = makeController(
      history: history,
      prompts: _FakePromptRepository(),
      engine: engine,
    );
    await controller.load();

    expect(await controller.translate('Hello'), isFalse);
    expect(controller.errorMessage, 'Could not reach the provider.');
    expect(controller.canRetry, isTrue);
    expect(controller.currentResult, isNull);
    expect(controller.history, isEmpty);
    expect(history.saveCalls, 0);
    expect(engine.requests.single.sourceLanguageName, isNull);

    engine.handler = (request) async => TranslationEngineResult(
          translatedText: 'မင်္ဂလာပါ',
          engineLabel: 'Model A',
        );
    expect(await controller.retry(), isTrue);

    expect(engine.requests, hasLength(2));
    expect(engine.requests.last.text, 'Hello');
    expect(engine.requests.last.sourceLanguageName, isNull);
    expect(controller.errorMessage, isNull);
    expect(controller.history, hasLength(1));
    expect(controller.currentResult, isNotNull);
  });

  test('retries a history entry with its original text, languages, and prompt',
      () async {
    final original = _entry(
      'h1',
      sourceCode: 'fr',
      targetCode: 'en',
      sourceText: 'Bonjour',
      translatedText: 'Hello',
      promptLabel: 'Formal',
      promptInstruction: 'Use formal English.',
    );
    final history = _FakeHistoryRepository(
      initial: <TranslationHistoryEntry>[original],
    );
    final engine = _FakeEngine(
      (request) async => TranslationEngineResult(
        translatedText: 'Hello again',
        engineLabel: 'Model A',
      ),
    );
    final controller = makeController(
      history: history,
      prompts: _FakePromptRepository(),
      engine: engine,
    );
    await controller.load();
    controller.setTargetLanguageCode('de');

    expect(await controller.retryEntry(original), isTrue);

    final request = engine.requests.single;
    expect(request.text, 'Bonjour');
    expect(request.sourceLanguageName, 'French');
    expect(request.targetLanguageName, 'English');
    expect(request.promptInstruction, 'Use formal English.');
    expect(controller.history, hasLength(2));
    expect(controller.history.first.translatedText, 'Hello again');
  });

  test('adds, selects, and removes custom prompts and persists each change',
      () async {
    final prompts = _FakePromptRepository();
    final controller = makeController(
      history: _FakeHistoryRepository(),
      prompts: prompts,
      engine: _FakeEngine((request) async => throw StateError('unused')),
    );
    await controller.load();

    expect(
      await controller.addCustomPrompt(label: '  ', instruction: 'Use it.'),
      isFalse,
    );
    expect(prompts.saveCalls, 0);
    expect(
      await controller.addCustomPrompt(
        label: '  Formal letter  ',
        instruction: '  Use a formal letter style.  ',
      ),
      isTrue,
    );
    expect(controller.customPrompts, hasLength(1));
    final prompt = controller.customPrompts.single;
    expect(prompt.label, 'Formal letter');
    expect(prompt.instruction, 'Use a formal letter style.');
    expect(prompts.saveCalls, 1);

    expect(controller.selectCustomPrompt('missing'), isFalse);
    expect(controller.selectCustomPrompt(prompt.id), isTrue);
    expect(controller.isUsingCustomPrompt, isTrue);
    expect(controller.activePromptLabel, 'Formal letter');
    expect(controller.activePromptCategoryLabel, 'Custom');

    expect(await controller.removeCustomPrompt(prompt.id), isTrue);
    expect(controller.customPrompts, isEmpty);
    expect(controller.selectedCustomPromptId, isNull);
    expect(controller.isUsingCustomPrompt, isFalse);
    expect(controller.activePromptLabel, 'Natural');
    expect(prompts.saveCalls, 2);
  });

  test('keeps the translation result when history saving fails', () async {
    final history = _FakeHistoryRepository()..failSave = true;
    final controller = makeController(
      history: history,
      prompts: _FakePromptRepository(),
      engine: _FakeEngine(
        (request) async => TranslationEngineResult(
          translatedText: 'Result',
          engineLabel: 'Model A',
        ),
      ),
    );
    await controller.load();

    expect(await controller.translate('Hello'), isTrue);

    expect(controller.currentResult?.translatedText, 'Result');
    expect(controller.history, hasLength(1));
    expect(controller.warningMessage, isNotNull);
  });

  test('ignores calls after dispose', () async {
    final controller = makeController(
      history: _FakeHistoryRepository(),
      prompts: _FakePromptRepository(),
      engine: _FakeEngine((request) async => throw StateError('unused')),
    );
    await controller.load();
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.dispose();

    expect(await controller.translate('Hello'), isFalse);
    expect(
      await controller.addCustomPrompt(label: 'A', instruction: 'B'),
      isFalse,
    );
    expect(notifications, 0);
  });
}
