import 'translator_exceptions.dart';
import 'translator_language.dart';

/// One saved translation result stored in local history.
final class TranslationHistoryEntry {
  factory TranslationHistoryEntry({
    required String id,
    required String sourceText,
    required String translatedText,
    required String sourceLanguageCode,
    required String targetLanguageCode,
    required String promptLabel,
    required String promptInstruction,
    required String engineLabel,
    required DateTime createdAt,
  }) {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const InvalidTranslationDataException(
        'Translation id must not be blank.',
      );
    }
    if (sourceText.trim().isEmpty) {
      throw const InvalidTranslationDataException(
        'Translation source text must not be blank.',
      );
    }
    if (translatedText.trim().isEmpty) {
      throw const InvalidTranslationDataException(
        'Translation result must not be blank.',
      );
    }
    final trimmedSourceCode = sourceLanguageCode.trim();
    final trimmedTargetCode = targetLanguageCode.trim();
    if (trimmedSourceCode.isEmpty || trimmedTargetCode.isEmpty) {
      throw const InvalidTranslationDataException(
        'Translation language codes must not be blank.',
      );
    }
    if (trimmedTargetCode == TranslatorLanguage.autoDetectCode) {
      throw const InvalidTranslationDataException(
        'Target language cannot be Auto detect.',
      );
    }
    final trimmedPromptLabel = promptLabel.trim();
    final trimmedPromptInstruction = promptInstruction.trim();
    if (trimmedPromptLabel.isEmpty || trimmedPromptInstruction.isEmpty) {
      throw const InvalidTranslationDataException(
        'Translation prompt details must not be blank.',
      );
    }
    final trimmedEngineLabel = engineLabel.trim();
    if (trimmedEngineLabel.isEmpty) {
      throw const InvalidTranslationDataException(
        'Translation engine label must not be blank.',
      );
    }
    return TranslationHistoryEntry._(
      id: trimmedId,
      sourceText: sourceText,
      translatedText: translatedText,
      sourceLanguageCode: trimmedSourceCode,
      targetLanguageCode: trimmedTargetCode,
      promptLabel: trimmedPromptLabel,
      promptInstruction: trimmedPromptInstruction,
      engineLabel: trimmedEngineLabel,
      createdAt: createdAt.toUtc(),
    );
  }

  const TranslationHistoryEntry._({
    required this.id,
    required this.sourceText,
    required this.translatedText,
    required this.sourceLanguageCode,
    required this.targetLanguageCode,
    required this.promptLabel,
    required this.promptInstruction,
    required this.engineLabel,
    required this.createdAt,
  });

  final String id;
  final String sourceText;
  final String translatedText;
  final String sourceLanguageCode;
  final String targetLanguageCode;
  final String promptLabel;
  final String promptInstruction;
  final String engineLabel;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TranslationHistoryEntry &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            sourceText == other.sourceText &&
            translatedText == other.translatedText &&
            sourceLanguageCode == other.sourceLanguageCode &&
            targetLanguageCode == other.targetLanguageCode &&
            promptLabel == other.promptLabel &&
            promptInstruction == other.promptInstruction &&
            engineLabel == other.engineLabel &&
            createdAt == other.createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        sourceText,
        translatedText,
        sourceLanguageCode,
        targetLanguageCode,
        promptLabel,
        promptInstruction,
        engineLabel,
        createdAt,
      );

  @override
  String toString() {
    return 'TranslationHistoryEntry(id: $id, '
        'sourceLanguageCode: $sourceLanguageCode, '
        'targetLanguageCode: $targetLanguageCode, '
        'provider: $engineLabel, createdAt: $createdAt)';
  }
}
