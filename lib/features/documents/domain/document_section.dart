import 'document_block.dart';
import 'document_equality.dart';
import 'document_validation.dart';

final class DocumentSection {
  DocumentSection({
    required String id,
    String? title,
    required List<DocumentBlock> blocks,
  })  : id = validateNonBlankDocumentValue(id, 'id'),
        title = title == null
            ? null
            : validateNonBlankDocumentValue(title, 'title'),
        blocks = List<DocumentBlock>.unmodifiable(blocks);

  final String id;
  final String? title;
  final List<DocumentBlock> blocks;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DocumentSection &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            title == other.title &&
            documentListEquals(blocks, other.blocks);
  }

  @override
  int get hashCode => Object.hash(id, title, documentListHash(blocks));

  @override
  String toString() {
    return 'DocumentSection(id: $id, title: $title, blocks: $blocks)';
  }
}
