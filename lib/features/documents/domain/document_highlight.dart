import 'document_validation.dart';

/// A reader's highlight on one whole paragraph of a document.
///
/// Highlights are stored apart from the canonical document JSON. A highlight
/// names its paragraph with [paragraphId] and does not change the paragraph
/// text or the document model.
final class DocumentHighlight {
  DocumentHighlight({required String paragraphId})
      : paragraphId = validateNonBlankDocumentValue(
          paragraphId,
          'paragraphId',
        );

  final String paragraphId;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DocumentHighlight &&
            runtimeType == other.runtimeType &&
            paragraphId == other.paragraphId;
  }

  @override
  int get hashCode => paragraphId.hashCode;

  @override
  String toString() => 'DocumentHighlight(paragraphId: $paragraphId)';
}
