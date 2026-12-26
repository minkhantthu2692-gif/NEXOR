import 'document_equality.dart';
import 'document_validation.dart';
import 'paragraph_alignment.dart';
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
    this.alignment = ParagraphAlignment.start,
  })  : runs = List<TextRun>.unmodifiable(runs),
        pageId = pageId == null
            ? null
            : validateNonBlankDocumentValue(pageId, 'pageId');

  final List<TextRun> runs;
  final String? pageId;
  final ParagraphAlignment alignment;

  ParagraphBlock copyWith({
    List<TextRun>? runs,
    String? pageId,
    ParagraphAlignment? alignment,
  }) {
    return ParagraphBlock(
      id: id,
      runs: runs ?? this.runs,
      pageId: pageId ?? this.pageId,
      alignment: alignment ?? this.alignment,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ParagraphBlock &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            pageId == other.pageId &&
            alignment == other.alignment &&
            documentListEquals(runs, other.runs);
  }

  @override
  int get hashCode =>
      Object.hash(id, pageId, alignment, documentListHash(runs));

  @override
  String toString() {
    return 'ParagraphBlock(id: $id, pageId: $pageId, '
        'alignment: $alignment, runs: $runs)';
  }
}
