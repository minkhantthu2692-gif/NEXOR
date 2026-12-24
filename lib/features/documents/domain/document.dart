import 'document_block.dart';
import 'document_equality.dart';
import 'document_exceptions.dart';
import 'document_metadata.dart';
import 'document_page.dart';
import 'document_provenance.dart';
import 'document_section.dart';
import 'document_validation.dart';

final class Document {
  Document({
    required String id,
    required DocumentMetadata metadata,
    required DocumentProvenance provenance,
    List<DocumentPage> pages = const <DocumentPage>[],
    required List<DocumentSection> sections,
  }) : this._(
          id: validateNonBlankDocumentValue(id, 'id'),
          metadata: metadata,
          provenance: provenance,
          pages: List<DocumentPage>.unmodifiable(pages),
          sections: List<DocumentSection>.unmodifiable(sections),
        );

  Document._({
    required this.id,
    required this.metadata,
    required this.provenance,
    required this.pages,
    required this.sections,
  }) {
    if (sections.isEmpty) {
      throw const InvalidDocumentException(
        'document must contain at least one section',
      );
    }

    final pageIds = <String>{};
    for (final page in pages) {
      if (!pageIds.add(page.id)) {
        throw InvalidDocumentException('duplicate page id: ${page.id}');
      }
    }

    final sectionIds = <String>{};
    final blockIds = <String>{};
    for (final section in sections) {
      if (!sectionIds.add(section.id)) {
        throw InvalidDocumentException('duplicate section id: ${section.id}');
      }
      for (final block in section.blocks) {
        if (!blockIds.add(block.id)) {
          throw InvalidDocumentException('duplicate block id: ${block.id}');
        }
        if (block is ParagraphBlock &&
            block.pageId != null &&
            !pageIds.contains(block.pageId)) {
          throw InvalidDocumentException(
            'paragraph ${block.id} references unknown page ${block.pageId}',
          );
        }
      }
    }
  }

  final String id;
  final DocumentMetadata metadata;
  final DocumentProvenance provenance;
  final List<DocumentPage> pages;
  final List<DocumentSection> sections;

  Document copyWith({
    String? id,
    DocumentMetadata? metadata,
    DocumentProvenance? provenance,
    List<DocumentPage>? pages,
    List<DocumentSection>? sections,
  }) {
    return Document(
      id: id ?? this.id,
      metadata: metadata ?? this.metadata,
      provenance: provenance ?? this.provenance,
      pages: pages ?? this.pages,
      sections: sections ?? this.sections,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Document &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            metadata == other.metadata &&
            provenance == other.provenance &&
            documentListEquals(pages, other.pages) &&
            documentListEquals(sections, other.sections);
  }

  @override
  int get hashCode => Object.hash(
        id,
        metadata,
        provenance,
        documentListHash(pages),
        documentListHash(sections),
      );

  @override
  String toString() {
    return 'Document(id: $id, metadata: $metadata, provenance: $provenance, '
        'pages: $pages, sections: $sections)';
  }
}
