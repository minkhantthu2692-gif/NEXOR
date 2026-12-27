/// Typed failures raised by translator local persistence and data decoding.
sealed class TranslatorException implements Exception {
  const TranslatorException(this.message);

  final String message;

  @override
  String toString() => 'TranslatorException: $message';
}

/// Raised when stored translator data is malformed or fails validation.
final class InvalidTranslationDataException extends TranslatorException {
  const InvalidTranslationDataException(super.message);
}

/// Raised when stored translator data uses an unsupported schema version.
final class UnsupportedTranslationSchemaException extends TranslatorException {
  const UnsupportedTranslationSchemaException({
    required this.foundVersion,
    required this.supportedVersion,
  }) : super(
          'Unsupported translation schema version $foundVersion '
          '(supported: $supportedVersion)',
        );

  final int foundVersion;
  final int supportedVersion;
}

/// Raised when translator local storage cannot complete an operation.
final class TranslatorOperationException extends TranslatorException {
  const TranslatorOperationException(super.message);
}
