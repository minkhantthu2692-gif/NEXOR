import 'dart:math';

import '../domain/document.dart';
import '../domain/document_block.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_section.dart';
import '../domain/paragraph_alignment.dart';
import '../domain/text_run.dart';

typedef DocumentParagraphIdGenerator = String Function(DateTime timestamp);

/// Pure-Dart content edit commands over the canonical document model.
///
/// It adds and removes paragraphs and changes the visible text or horizontal
/// alignment of one paragraph while preserving every other part of the
/// document. Each successful edit updates `metadata.updatedAt` through the
/// injected clock.
///
/// It does not split, merge, or reorder paragraphs, add or remove sections or
/// pages, and it does not change metadata other than `updatedAt`, pages, or
/// provenance.
final class DocumentContentEditor {
  DocumentContentEditor({
    DateTime Function()? clock,
    DocumentParagraphIdGenerator? idGenerator,
  })  : _clock = clock ?? DateTime.now,
        _idGenerator = idGenerator ?? _generateId;

  final DateTime Function() _clock;
  final DocumentParagraphIdGenerator _idGenerator;

  /// Appends an empty paragraph to the section identified by [sectionId].
  ///
  /// The new paragraph gets a generated ID, an empty `runs` list, default
  /// [ParagraphAlignment.start], and no page reference. Existing blocks and
  /// every other document field stay unchanged except `metadata.updatedAt`.
  /// Throws [InvalidDocumentException] when [sectionId] is blank or unknown,
  /// or when the generated paragraph ID is blank or already in use.
  Document addParagraph(Document document, {required String sectionId}) {
    if (sectionId.trim().isEmpty) {
      throw const InvalidDocumentException('sectionId must not be empty');
    }
    final sectionIndex =
        document.sections.indexWhere((section) => section.id == sectionId);
    if (sectionIndex < 0) {
      throw InvalidDocumentException('section "$sectionId" was not found');
    }
    final now = _clock().toUtc();
    final paragraph = ParagraphBlock(
      id: _idGenerator(now),
      runs: const <TextRun>[],
    );
    final existingIds = <String>{
      for (final section in document.sections)
        for (final block in section.blocks) block.id,
    };
    if (existingIds.contains(paragraph.id)) {
      throw InvalidDocumentException(
        'duplicate paragraph id: ${paragraph.id}',
      );
    }
    final sections = <DocumentSection>[
      for (var index = 0; index < document.sections.length; index++)
        if (index == sectionIndex)
          DocumentSection(
            id: document.sections[index].id,
            title: document.sections[index].title,
            blocks: <DocumentBlock>[
              ...document.sections[index].blocks,
              paragraph,
            ],
          )
        else
          document.sections[index],
    ];
    return document.copyWith(
      metadata: document.metadata.copyWith(updatedAt: now),
      sections: sections,
    );
  }

  /// Removes the paragraph identified by [paragraphId].
  ///
  /// Its section is kept even when it becomes empty. Every other block,
  /// section, metadata field, page, and provenance value stays unchanged
  /// except `metadata.updatedAt`. Throws [InvalidDocumentException] when
  /// [paragraphId] is blank or no such paragraph exists.
  Document removeParagraph(
    Document document, {
    required String paragraphId,
  }) {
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

  static String _generateId(DateTime timestamp) {
    final random = Random.secure();
    final randomHex = List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final timePart = timestamp.microsecondsSinceEpoch.toRadixString(36);
    return 'paragraph-$timePart-$randomHex';
  }
}
