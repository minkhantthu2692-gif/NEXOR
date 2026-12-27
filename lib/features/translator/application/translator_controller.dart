import 'dart:math';

import '../domain/custom_translation_prompt.dart';
import '../domain/custom_translation_prompt_repository.dart';
import '../domain/translation_engine.dart';
import '../domain/translation_history_entry.dart';
import '../domain/translation_history_repository.dart';
import '../domain/translation_prompt_style.dart';
import '../domain/translator_exceptions.dart';
import '../domain/translator_language.dart';

typedef TranslatorListener = void Function();

/// Lifecycle of the initial translator history/prompt load.
enum TranslatorStatus { loading, ready, error }

final class _PendingTranslation {
  const _PendingTranslation({
    required this.text,
    required this.sourceLanguageCode,
    required this.sourceLanguageName,
    required this.targetLanguageCode,
    required this.targetLanguageName,
    required this.promptLabel,
    required this.promptInstruction,
  });

  final String text;
  final String sourceLanguageCode;
  final String? sourceLanguageName;
  final String targetLanguageCode;
  final String targetLanguageName;
  final String promptLabel;
  final String promptInstruction;
}

/// Pure-Dart translator state: language selection, prompt selection, input
/// limit enforcement, translation execution through an optional
/// [TranslationEngine], local history, and custom prompts.
final class TranslatorController {
  TranslatorController({
    required TranslationHistoryRepository historyRepository,
    required CustomTranslationPromptRepository promptRepository,
    required TranslationEngine engine,
    required int Function() inputLimitProvider,
    DateTime Function()? clock,
    String Function(String prefix)? idGenerator,
  })  : _historyRepository = historyRepository,
        _promptRepository = promptRepository,
        _engine = engine,
        _inputLimitProvider = inputLimitProvider,
        _clock = clock ?? DateTime.now,
        _idGenerator = idGenerator;

  static const int maxHistoryEntries = 100;

  final TranslationHistoryRepository _historyRepository;
  final CustomTranslationPromptRepository _promptRepository;
  final TranslationEngine _engine;
  final int Function() _inputLimitProvider;
  final DateTime Function() _clock;
  final String Function(String prefix)? _idGenerator;
  final List<TranslatorListener> _listeners = <TranslatorListener>[];
  final Random _random = Random.secure();

  TranslatorStatus _status = TranslatorStatus.loading;
  TranslatorException? _loadError;
  List<TranslationHistoryEntry> _history = const <TranslationHistoryEntry>[];
  List<CustomTranslationPrompt> _customPrompts =
      const <CustomTranslationPrompt>[];
  String _sourceLanguageCode = TranslatorLanguages.defaultSourceCode;
  String _targetLanguageCode = TranslatorLanguages.defaultTargetCode;
  String _selectedPromptStyleId = TranslationPromptStyle.defaultStyleId;
  String? _selectedCustomPromptId;
  bool _isTranslating = false;
  bool _isDisposed = false;
  TranslationHistoryEntry? _currentResult;
  String? _errorMessage;
  String? _warningMessage;
  _PendingTranslation? _lastRequest;

  TranslatorStatus get status => _status;
  TranslatorException? get loadError => _loadError;
  List<TranslationHistoryEntry> get history => _history;
  List<CustomTranslationPrompt> get customPrompts => _customPrompts;
  String get sourceLanguageCode => _sourceLanguageCode;
  String get targetLanguageCode => _targetLanguageCode;
  String get selectedPromptStyleId => _selectedPromptStyleId;
  String? get selectedCustomPromptId => _selectedCustomPromptId;
  bool get isTranslating => _isTranslating;
  bool get isDisposed => _isDisposed;
  TranslationHistoryEntry? get currentResult => _currentResult;
  String? get errorMessage => _errorMessage;
  String? get warningMessage => _warningMessage;

  int get inputLimit => _inputLimitProvider();
  bool get canRetry => _lastRequest != null && !_isTranslating;

  CustomTranslationPrompt? get _selectedCustomPrompt {
    final id = _selectedCustomPromptId;
    if (id == null) {
      return null;
    }
    for (final prompt in _customPrompts) {
      if (prompt.id == id) {
        return prompt;
      }
    }
    return null;
  }

  bool get isUsingCustomPrompt => _selectedCustomPrompt != null;

  String get activePromptLabel {
    final custom = _selectedCustomPrompt;
    if (custom != null) {
      return custom.label;
    }
    return TranslationPromptStyle.byId(_selectedPromptStyleId)?.label ??
        TranslationPromptStyle.byId(TranslationPromptStyle.defaultStyleId)!
            .label;
  }

  String get activePromptInstruction {
    final custom = _selectedCustomPrompt;
    if (custom != null) {
      return custom.instruction;
    }
    return TranslationPromptStyle.byId(_selectedPromptStyleId)?.instruction ??
        TranslationPromptStyle.byId(TranslationPromptStyle.defaultStyleId)!
            .instruction;
  }

  String get activePromptCategoryLabel {
    if (isUsingCustomPrompt) {
      return 'Custom';
    }
    return TranslationPromptStyle.byId(_selectedPromptStyleId)
            ?.category
            .label ??
        TranslationPromptCategory.general.label;
  }

  void addListener(TranslatorListener listener) {
    if (_isDisposed) {
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(TranslatorListener listener) {
    _listeners.remove(listener);
  }

  void dispose() {
    _isDisposed = true;
    _listeners.clear();
  }

  Future<void> load() async {
    if (_isDisposed) {
      return;
    }
    _status = TranslatorStatus.loading;
    _loadError = null;
    _errorMessage = null;
    _warningMessage = null;
    _notify();

    try {
      final history = await _historyRepository.load();
      final prompts = await _promptRepository.load();
      if (_isDisposed) {
        return;
      }
      _history = List<TranslationHistoryEntry>.unmodifiable(history);
      _customPrompts = List<CustomTranslationPrompt>.unmodifiable(prompts);
      if (_selectedCustomPromptId != null && _selectedCustomPrompt == null) {
        _selectedCustomPromptId = null;
      }
      _status = TranslatorStatus.ready;
    } on TranslatorException catch (error) {
      if (_isDisposed) {
        return;
      }
      _loadError = error;
      _status = TranslatorStatus.error;
    } on Object {
      if (_isDisposed) {
        return;
      }
      _loadError = const TranslatorOperationException(
        'Translator data could not be loaded from local storage.',
      );
      _status = TranslatorStatus.error;
    }
    _notify();
  }

  bool setSourceLanguageCode(String code) {
    if (_isDisposed || !TranslatorLanguages.isKnownCode(code)) {
      return false;
    }
    if (_sourceLanguageCode == code) {
      return true;
    }
    _sourceLanguageCode = code;
    _notify();
    return true;
  }

  bool setTargetLanguageCode(String code) {
    if (_isDisposed || !TranslatorLanguages.isSelectableLanguageCode(code)) {
      return false;
    }
    if (_targetLanguageCode == code) {
      return true;
    }
    _targetLanguageCode = code;
    _notify();
    return true;
  }

  bool swapLanguages() {
    if (_isDisposed ||
        _sourceLanguageCode == TranslatorLanguage.autoDetectCode) {
      return false;
    }
    final previousSource = _sourceLanguageCode;
    _sourceLanguageCode = _targetLanguageCode;
    _targetLanguageCode = previousSource;
    _notify();
    return true;
  }

  bool selectBuiltInPromptStyle(String styleId) {
    if (_isDisposed || TranslationPromptStyle.byId(styleId) == null) {
      return false;
    }
    if (_selectedPromptStyleId == styleId && _selectedCustomPromptId == null) {
      return true;
    }
    _selectedPromptStyleId = styleId;
    _selectedCustomPromptId = null;
    _notify();
    return true;
  }

  bool selectCustomPrompt(String promptId) {
    if (_isDisposed) {
      return false;
    }
    final exists = _customPrompts.any((prompt) => prompt.id == promptId);
    if (!exists) {
      return false;
    }
    if (_selectedCustomPromptId == promptId) {
      return true;
    }
    _selectedCustomPromptId = promptId;
    _notify();
    return true;
  }

  /// Validates and translates [text] with the current language and prompt
  /// selections. The configured input limit is enforced before any engine
  /// request is made.
  Future<bool> translate(String text) {
    if (_isDisposed || _status != TranslatorStatus.ready || _isTranslating) {
      return Future<bool>.value(false);
    }
    final source = TranslatorLanguages.byCode(_sourceLanguageCode) ??
        TranslatorLanguage.autoDetect;
    final target = TranslatorLanguages.byCode(_targetLanguageCode);
    if (target == null || target.isAutoDetect) {
      _errorMessage = 'Choose a target language.';
      _notify();
      return Future<bool>.value(false);
    }
    return _run(
      _PendingTranslation(
        text: text.trim(),
        sourceLanguageCode: source.code,
        sourceLanguageName: source.isAutoDetect ? null : source.name,
        targetLanguageCode: target.code,
        targetLanguageName: target.name,
        promptLabel: activePromptLabel,
        promptInstruction: activePromptInstruction,
      ),
    );
  }

  /// Retries the last submitted translation request.
  Future<bool> retry() {
    final last = _lastRequest;
    if (last == null) {
      return Future<bool>.value(false);
    }
    return _run(last);
  }

  /// Retries one saved history entry with its original text, languages, and
  /// prompt instruction.
  Future<bool> retryEntry(TranslationHistoryEntry entry) {
    return _run(
      _PendingTranslation(
        text: entry.sourceText.trim(),
        sourceLanguageCode: entry.sourceLanguageCode,
        sourceLanguageName:
            entry.sourceLanguageCode == TranslatorLanguage.autoDetectCode
                ? null
                : TranslatorLanguages.nameFor(entry.sourceLanguageCode),
        targetLanguageCode: entry.targetLanguageCode,
        targetLanguageName:
            TranslatorLanguages.nameFor(entry.targetLanguageCode),
        promptLabel: entry.promptLabel,
        promptInstruction: entry.promptInstruction,
      ),
    );
  }

  Future<bool> _run(_PendingTranslation pending) async {
    if (_isDisposed || _isTranslating) {
      return false;
    }
    if (pending.text.isEmpty) {
      _errorMessage = 'Enter text to translate.';
      _currentResult = null;
      _notify();
      return false;
    }
    final characterCount = pending.text.runes.length;
    final limit = inputLimit;
    if (characterCount > limit) {
      _errorMessage = 'Text is $characterCount characters. The limit is '
          '$limit characters. Shorten the text or change the limit in '
          'Settings.';
      _currentResult = null;
      _notify();
      return false;
    }

    _lastRequest = pending;
    _isTranslating = true;
    _errorMessage = null;
    _warningMessage = null;
    _currentResult = null;
    _notify();
    try {
      final result = await _engine.translate(
        TranslationEngineRequest(
          text: pending.text,
          sourceLanguageName: pending.sourceLanguageName,
          targetLanguageName: pending.targetLanguageName,
          promptInstruction: pending.promptInstruction,
        ),
      );
      if (_isDisposed) {
        return false;
      }
      final entry = TranslationHistoryEntry(
        id: _generateId('translation'),
        sourceText: pending.text,
        translatedText: result.translatedText,
        sourceLanguageCode: pending.sourceLanguageCode,
        targetLanguageCode: pending.targetLanguageCode,
        promptLabel: pending.promptLabel,
        promptInstruction: pending.promptInstruction,
        engineLabel: result.engineLabel,
        createdAt: _nowUtc(),
      );
      _currentResult = entry;
      final nextHistory = <TranslationHistoryEntry>[entry, ..._history];
      if (nextHistory.length > maxHistoryEntries) {
        nextHistory.removeRange(maxHistoryEntries, nextHistory.length);
      }
      _history = List<TranslationHistoryEntry>.unmodifiable(nextHistory);
      try {
        await _historyRepository.save(_history);
      } on Object {
        if (!_isDisposed) {
          _warningMessage = 'The translation was not saved to local history.';
        }
      }
      return !_isDisposed;
    } on TranslationEngineException catch (error) {
      if (_isDisposed) {
        return false;
      }
      _errorMessage = error.message;
      return false;
    } on Object {
      if (_isDisposed) {
        return false;
      }
      _errorMessage =
          'The translation could not be completed. Please try again.';
      return false;
    } finally {
      if (!_isDisposed) {
        _isTranslating = false;
        _notify();
      }
    }
  }

  Future<bool> addCustomPrompt({
    required String label,
    required String instruction,
  }) async {
    if (_isDisposed || _status != TranslatorStatus.ready || _isTranslating) {
      return false;
    }
    final CustomTranslationPrompt prompt;
    try {
      prompt = CustomTranslationPrompt(
        id: _generateId('translateprompt'),
        label: label,
        instruction: instruction,
        createdAt: _nowUtc(),
      );
    } on TranslatorException {
      return false;
    }
    final next = <CustomTranslationPrompt>[prompt, ..._customPrompts];
    try {
      await _promptRepository.save(next);
    } on Object {
      if (!_isDisposed) {
        _errorMessage = 'The custom prompt could not be saved.';
        _notify();
      }
      return false;
    }
    if (_isDisposed) {
      return false;
    }
    _customPrompts = List<CustomTranslationPrompt>.unmodifiable(next);
    _notify();
    return true;
  }

  Future<bool> removeCustomPrompt(String promptId) async {
    if (_isDisposed || _status != TranslatorStatus.ready || _isTranslating) {
      return false;
    }
    if (!_customPrompts.any((prompt) => prompt.id == promptId)) {
      return false;
    }
    final next = _customPrompts
        .where((prompt) => prompt.id != promptId)
        .toList(growable: false);
    try {
      await _promptRepository.save(next);
    } on Object {
      if (!_isDisposed) {
        _errorMessage = 'The custom prompt could not be removed.';
        _notify();
      }
      return false;
    }
    if (_isDisposed) {
      return false;
    }
    _customPrompts = List<CustomTranslationPrompt>.unmodifiable(next);
    if (_selectedCustomPromptId == promptId) {
      _selectedCustomPromptId = null;
    }
    _notify();
    return true;
  }

  /// Recently used languages derived from local history (newest first).
  List<TranslatorLanguage> recentLanguages({int limit = 4}) {
    final seen = <String>{};
    final result = <TranslatorLanguage>[];
    for (final entry in _history) {
      for (final code in <String>[
        entry.targetLanguageCode,
        entry.sourceLanguageCode,
      ]) {
        if (code == TranslatorLanguage.autoDetectCode) {
          continue;
        }
        if (!seen.add(code)) {
          continue;
        }
        final language = TranslatorLanguages.byCode(code);
        if (language == null) {
          continue;
        }
        result.add(language);
        if (result.length >= limit) {
          return List<TranslatorLanguage>.unmodifiable(result);
        }
      }
    }
    return List<TranslatorLanguage>.unmodifiable(result);
  }

  /// Frequently used languages derived from local history (most used first,
  /// ties broken by most recent use).
  List<TranslatorLanguage> frequentLanguages({int limit = 4}) {
    final counts = <String, int>{};
    final lastSeen = <String, int>{};
    for (var index = 0; index < _history.length; index++) {
      final entry = _history[index];
      for (final code in <String>[
        entry.targetLanguageCode,
        entry.sourceLanguageCode,
      ]) {
        if (code == TranslatorLanguage.autoDetectCode ||
            TranslatorLanguages.byCode(code) == null) {
          continue;
        }
        counts[code] = (counts[code] ?? 0) + 1;
        lastSeen.putIfAbsent(code, () => index);
      }
    }
    final codes = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        if (byCount != 0) {
          return byCount;
        }
        return lastSeen[a]!.compareTo(lastSeen[b]!);
      });
    return List<TranslatorLanguage>.unmodifiable(
      codes
          .take(limit)
          .map((code) => TranslatorLanguages.byCode(code)!)
          .toList(growable: false),
    );
  }

  DateTime _nowUtc() => _clock().toUtc();

  String _generateId(String prefix) {
    final generator = _idGenerator;
    if (generator != null) {
      return generator(prefix);
    }
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    final micros = _nowUtc().microsecondsSinceEpoch.toRadixString(36);
    return '$prefix-$micros-$hex';
  }

  void _notify() {
    if (_isDisposed) {
      return;
    }
    for (final listener in List<TranslatorListener>.of(_listeners)) {
      listener();
    }
  }
}
