/// Typed failures raised by AI configuration storage and operations.
sealed class AiConfigurationException implements Exception {
  const AiConfigurationException(this.message);

  final String message;

  @override
  String toString() => 'AiConfigurationException: $message';
}

/// Raised when AI configuration values are invalid.
final class InvalidAiConfigurationException extends AiConfigurationException {
  const InvalidAiConfigurationException(super.message);
}

/// Raised when stored AI configuration uses a schema this build cannot read.
final class UnsupportedAiConfigurationSchemaException
    extends AiConfigurationException {
  const UnsupportedAiConfigurationSchemaException({
    required this.foundVersion,
    required this.supportedVersion,
  }) : super(
          'Unsupported AI configuration schema version $foundVersion '
          '(supported: $supportedVersion)',
        );

  final int foundVersion;
  final int supportedVersion;
}

/// Raised when AI configuration cannot be loaded, saved, or updated for an
/// operational reason.
final class AiOperationException extends AiConfigurationException {
  const AiOperationException(super.message);
}
