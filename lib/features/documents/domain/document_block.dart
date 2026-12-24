import 'document_equality.dart';
import 'document_validation.dart';
import 'text_run.dart';

sealed class DocumentBlock {
  DocumentBlock({required String id})
      : id = validateNonBlankDocumentValue(id, 'id');

  final String id;
}

final class ParagraphBlock extends DocumentBlock {
  ParagraphBlock({
    required super.id,
    required List<TextRun> runs,
    String? pageId,
  })  : runs = List<TextRun>.unmodifiable(runs),
        pageId = pageId == null
            ? null
            : validateNonBlankDocumentValue(pageId, 'pageId');

  final List<TextRun> runs;
  final String? pageId;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ParagraphBlock &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            pageId == other.pageId &&
            documentListEquals(runs, other.runs);
  }

  @override
  int get hashCode => Object.hash(id, pageId, documentListHash(runs));

  @override
  String toString() {
    return 'ParagraphBlock(id: $id, pageId: $pageId, runs: $runs)';
  }
}
