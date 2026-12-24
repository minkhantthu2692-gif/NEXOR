/// Typed failures raised while loading or saving app settings.
sealed class SettingsException implements Exception {
  const SettingsException(this.message);

  final String message;

  @override
  String toString() => 'SettingsException: $message';
}

/// Raised when stored settings cannot be decoded or contain invalid values.
final class InvalidSettingsException extends SettingsException {
  const InvalidSettingsException(this.reason) : super(reason);

  final String reason;
}

/// Raised when settings cannot be loaded or saved for a reason not represented
/// by a more specific settings error, such as an unexpected storage failure.
final class SettingsOperationException extends SettingsException {
  const SettingsOperationException(super.message);
}

/// Raised when stored settings use a schema version this build cannot read.
final class UnsupportedSettingsSchemaException extends SettingsException {
  const UnsupportedSettingsSchemaException({
    required this.foundVersion,
    required this.supportedVersion,
  }) : super(
          'Unsupported settings schema version $foundVersion '
          '(supported: $supportedVersion)',
        );

  final int foundVersion;
  final int supportedVersion;
}
