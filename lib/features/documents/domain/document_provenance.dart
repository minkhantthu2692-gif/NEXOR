import 'document_exceptions.dart';
import 'document_validation.dart';

enum DocumentSourceType { created, imported, scanned, derived }

final class DocumentProvenance {
  DocumentProvenance({
    required this.source,
    String? sourceFileName,
    DateTime? importedAt,
  })  : sourceFileName = sourceFileName == null
            ? null
            : _validateSourceFileName(sourceFileName),
        importedAt = importedAt == null
            ? null
            : validateUtcDocumentDateTime(importedAt, 'importedAt') {
    if (source == DocumentSourceType.created) {
      if (this.sourceFileName != null || this.importedAt != null) {
        throw const InvalidDocumentException(
          'created documents must not have sourceFileName or importedAt',
        );
      }
    } else if (this.importedAt == null) {
      throw InvalidDocumentException(
        '${source.name} documents require importedAt',
      );
    }
  }

  final DocumentSourceType source;
  final String? sourceFileName;
  final DateTime? importedAt;

  static String _validateSourceFileName(String value) {
    final validated = validateNonBlankDocumentValue(value, 'sourceFileName');
    final trimmed = validated.trim();
    if (trimmed == '.' || trimmed == '..') {
      throw const InvalidDocumentException(
        'sourceFileName must not be "." or ".."',
      );
    }
    if (validated.contains('/') ||
        validated.contains('\\') ||
        validated.contains('\u0000')) {
      throw const InvalidDocumentException(
        'sourceFileName must be a plain file name',
      );
    }
    return validated;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DocumentProvenance &&
            runtimeType == other.runtimeType &&
            source == other.source &&
            sourceFileName == other.sourceFileName &&
            importedAt == other.importedAt;
  }

  @override
  int get hashCode => Object.hash(source, sourceFileName, importedAt);

  @override
  String toString() {
    return 'DocumentProvenance(source: $source, '
        'sourceFileName: $sourceFileName, importedAt: $importedAt)';
  }
}
