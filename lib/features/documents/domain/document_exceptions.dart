sealed class DocumentException implements Exception {
  const DocumentException(this.message);

  final String message;

  @override
  String toString() => 'DocumentException: $message';
}

final class InvalidDocumentException extends DocumentException {
  const InvalidDocumentException(this.reason) : super(reason);

  final String reason;
}

final class UnsupportedDocumentSchemaException extends DocumentException {
  const UnsupportedDocumentSchemaException({
    required this.foundVersion,
    required this.supportedVersion,
  }) : super(
          'Unsupported document schema version $foundVersion '
          '(supported: $supportedVersion)',
        );

  final int foundVersion;
  final int supportedVersion;
}
