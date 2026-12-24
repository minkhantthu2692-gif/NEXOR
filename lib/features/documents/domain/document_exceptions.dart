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

final class InvalidDocumentIdException extends DocumentException {
  const InvalidDocumentIdException(this.documentId, this.reason)
      : super('Invalid document id "$documentId": $reason');

  final String documentId;
  final String reason;
}

final class DocumentNotFoundException extends DocumentException {
  const DocumentNotFoundException(this.documentId)
      : super('Document not found: "$documentId"');

  final String documentId;
}

final class DocumentAlreadyExistsException extends DocumentException {
  const DocumentAlreadyExistsException(this.documentId)
      : super('Document already exists: "$documentId"');

  final String documentId;
}

final class DocumentStorageException extends DocumentException {
  const DocumentStorageException(
    this.operation, {
    this.documentId,
    this.cause,
  }) : super(
          'Document storage $operation failed'
          '${documentId == null ? '' : ' for "$documentId"'}'
          '${cause == null ? '' : ': $cause'}',
        );

  final String operation;
  final String? documentId;
  final Object? cause;
}

/// Raised when document work fails for a reason not represented by a more
/// specific [DocumentException], such as an unexpected repository failure.
final class DocumentOperationException extends DocumentException {
  const DocumentOperationException(super.message);
}
