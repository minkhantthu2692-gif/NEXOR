/// Input sent to a translation engine.
final class TranslationEngineRequest {
  const TranslationEngineRequest({
    required this.text,
    required this.sourceLanguageName,
    required this.targetLanguageName,
    required this.promptInstruction,
  });

  final String text;

  /// `null` asks the engine to detect the source language automatically.
  final String? sourceLanguageName;
  final String targetLanguageName;
  final String promptInstruction;
}

/// Successful output from a translation engine.
final class TranslationEngineResult {
  factory TranslationEngineResult({
    required String translatedText,
    required String engineLabel,
  }) {
    final trimmedText = translatedText.trim();
    if (trimmedText.isEmpty) {
      throw const TranslationEngineException(
        TranslationEngineErrorKind.invalidResponse,
        'The provider did not return a translation.',
      );
    }
    final trimmedLabel = engineLabel.trim();
    if (trimmedLabel.isEmpty) {
      throw const TranslationEngineException(
        TranslationEngineErrorKind.invalidResponse,
        'The provider did not return a model label.',
      );
    }
    return TranslationEngineResult._(
      translatedText: trimmedText,
      engineLabel: trimmedLabel,
    );
  }

  const TranslationEngineResult._({
    required this.translatedText,
    required this.engineLabel,
  });

  final String translatedText;
  final String engineLabel;
}

/// Classification for translation engine failures.
enum TranslationEngineErrorKind {
  notConfigured,
  unauthorized,
  network,
  notFound,
  rateLimited,
  server,
  invalidResponse,
  secureStorage,
  unknown,
}

/// Typed, non-secret translation engine failure for user-facing guidance.
final class TranslationEngineException implements Exception {
  const TranslationEngineException(this.kind, this.message);

  final TranslationEngineErrorKind kind;
  final String message;

  @override
  String toString() {
    return 'TranslationEngineException(kind: $kind, message: $message)';
  }
}

/// Contract for an optional translation engine.
abstract interface class TranslationEngine {
  Future<TranslationEngineResult> translate(TranslationEngineRequest request);
}
