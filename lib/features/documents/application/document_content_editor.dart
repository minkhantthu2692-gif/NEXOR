import '../domain/document.dart';
import '../domain/document_block.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_section.dart';
import '../domain/paragraph_alignment.dart';
import '../domain/text_run.dart';

/// Pure-Dart content edit commands over the canonical document model.
///
/// This is the first editor use case: it changes the visible text of one
/// paragraph or its horizontal alignment while preserving every other part of
/// the document. Each successful edit updates `metadata.updatedAt` through the
/// injected clock.
///
/// It does not add, remove, split, merge, or reorder paragraphs, sections, or
/// pages, and it does not change metadata other than `updatedAt`, pages, or
/// provenance.
final class DocumentContentEditor {
  DocumentContentEditor({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// Replaces the visible text of paragraph [paragraphId] with [text].
  ///
  /// Empty [text] becomes an empty `runs` list. Non-empty [text] becomes one
  /// [TextRun], so previous run splits in that paragraph are merged. Every
  /// other paragraph, block, section, metadata field, page, and provenance
  /// value stays unchanged. Throws [InvalidDocumentException] when the
  /// paragraph does not exist or the ID is blank.
  Document updateParagraphText(
    Document document, {
    required String paragraphId,
    required String text,
  }) {
    return _updateParagraph(
      document,
      paragraphId,
      (paragraph) => paragraph.copyWith(
        runs: text.isEmpty ? const <TextRun>[] : <TextRun>[TextRun(text: text)],
      ),
    );
  }

  /// Sets the horizontal [alignment] of paragraph [paragraphId].
  ///
  /// Throws [InvalidDocumentException] when the paragraph does not exist or
  /// the ID is blank.
  Document updateParagraphAlignment(
    Document document, {
    required String paragraphId,
    required ParagraphAlignment alignment,
  }) {
    return _updateParagraph(
      document,
      paragraphId,
      (paragraph) => paragraph.copyWith(alignment: alignment),
    );
  }

  Document _updateParagraph(
    Document document,
    String paragraphId,
    ParagraphBlock Function(ParagraphBlock paragraph) update,
  ) {
    if (paragraphId.trim().isEmpty) {
      throw const InvalidDocumentException('paragraphId must not be empty');
    }
    var found = false;
    final sections = <DocumentSection>[];
    for (final section in document.sections) {
      final blocks = <DocumentBlock>[];
      for (final block in section.blocks) {
        if (block is ParagraphBlock && block.id == paragraphId) {
          found = true;
          blocks.add(update(block));
        } else {
          blocks.add(block);
        }
      }
      sections.add(
        DocumentSection(id: section.id, title: section.title, blocks: blocks),
      );
    }
    if (!found) {
      throw InvalidDocumentException(
        'paragraph "$paragraphId" was not found',
      );
    }
    return document.copyWith(
      metadata: document.metadata.copyWith(updatedAt: _clock().toUtc()),
      sections: sections,
    );
  }
}
