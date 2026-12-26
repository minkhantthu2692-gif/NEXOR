import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/application/document_content_editor.dart';
import 'package:universal_document_studio/features/documents/domain/document.dart';
import 'package:universal_document_studio/features/documents/domain/document_block.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_metadata.dart';
import 'package:universal_document_studio/features/documents/domain/document_page.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';
import 'package:universal_document_studio/features/documents/domain/document_section.dart';
import 'package:universal_document_studio/features/documents/domain/paragraph_alignment.dart';
import 'package:universal_document_studio/features/documents/domain/text_run.dart';

final _createdAt = DateTime.utc(2026, 12, 24, 10, 30);
final _updatedAt = DateTime.utc(2026, 12, 24, 11, 45);
final _editedAt = DateTime.utc(2026, 12, 26, 12);

Document _document() {
  return Document(
    id: 'doc-1',
    metadata: DocumentMetadata(
      title: 'Field Notes',
      authors: const <String>['Ada Lovelace'],
      createdAt: _createdAt,
      updatedAt: _updatedAt,
    ),
    provenance: DocumentProvenance(
      source: DocumentSourceType.imported,
      sourceFileName: 'field-notes.pdf',
      importedAt: DateTime.utc(2026, 12, 24, 10, 29),
    ),
    pages: <DocumentPage>[DocumentPage(id: 'page-1', label: 'Cover')],
    sections: <DocumentSection>[
      DocumentSection(
        id: 'sec-1',
        title: 'Introduction',
        blocks: <DocumentBlock>[
          ParagraphBlock(
            id: 'p-1',
            pageId: 'page-1',
            runs: <TextRun>[
              TextRun(text: 'Hello '),
              TextRun(text: 'world'),
            ],
          ),
          ParagraphBlock(
            id: 'p-2',
            alignment: ParagraphAlignment.center,
            runs: <TextRun>[TextRun(text: 'Second')],
          ),
        ],
      ),
      DocumentSection(
        id: 'sec-2',
        blocks: <DocumentBlock>[
          ParagraphBlock(id: 'p-3', runs: const <TextRun>[]),
        ],
      ),
    ],
  );
}

DocumentContentEditor _editor() {
  return DocumentContentEditor(clock: () => _editedAt);
}

void main() {
  group('DocumentContentEditor.updateParagraphText', () {
    test('replaces runs in one paragraph and preserves the rest', () {
      final original = _document();

      final updated = _editor().updateParagraphText(
        original,
        paragraphId: 'p-1',
        text: 'New text',
      );

      expect(updated.id, original.id);
      expect(updated.provenance, original.provenance);
      expect(updated.pages, original.pages);
      expect(updated.metadata.title, original.metadata.title);
      expect(updated.metadata.authors, original.metadata.authors);
      expect(updated.metadata.createdAt, original.metadata.createdAt);
      expect(updated.metadata.updatedAt, _editedAt);

      final firstSection = updated.sections.first;
      expect(firstSection.id, original.sections.first.id);
      expect(firstSection.title, original.sections.first.title);
      final edited = firstSection.blocks[0] as ParagraphBlock;
      expect(edited.id, 'p-1');
      expect(edited.pageId, 'page-1');
      expect(edited.runs, <TextRun>[TextRun(text: 'New text')]);
      expect(firstSection.blocks[1], original.sections.first.blocks[1]);
      expect(updated.sections[1], original.sections[1]);
      expect(original.sections.first.blocks[0], isNot(equals(edited)));
    });

    test('uses an empty runs list for empty text', () {
      final updated = _editor().updateParagraphText(
        _document(),
        paragraphId: 'p-1',
        text: '',
      );

      final edited = updated.sections.first.blocks[0] as ParagraphBlock;
      expect(edited.runs, isEmpty);
    });

    test('keeps whitespace-only text as a single run', () {
      final updated = _editor().updateParagraphText(
        _document(),
        paragraphId: 'p-1',
        text: '  \n  ',
      );

      final edited = updated.sections.first.blocks[0] as ParagraphBlock;
      expect(edited.runs, <TextRun>[TextRun(text: '  \n  ')]);
    });

    test('keeps the paragraph alignment unchanged', () {
      final updated = _editor().updateParagraphText(
        _document(),
        paragraphId: 'p-2',
        text: 'Changed',
      );

      final edited = updated.sections.first.blocks[1] as ParagraphBlock;
      expect(edited.alignment, ParagraphAlignment.center);
    });

    test('finds paragraphs in every section', () {
      final updated = _editor().updateParagraphText(
        _document(),
        paragraphId: 'p-3',
        text: 'Added to empty paragraph',
      );

      final edited = updated.sections[1].blocks[0] as ParagraphBlock;
      expect(edited.runs, <TextRun>[TextRun(text: 'Added to empty paragraph')]);
    });

    test('throws for a missing or blank paragraph id', () {
      final editor = _editor();
      expect(
        () => editor.updateParagraphText(
          _document(),
          paragraphId: 'p-missing',
          text: 'Text',
        ),
        throwsA(
          isA<InvalidDocumentException>().having(
            (error) => error.reason,
            'reason',
            contains('p-missing'),
          ),
        ),
      );
      expect(
        () => editor.updateParagraphText(
          _document(),
          paragraphId: '  ',
          text: 'Text',
        ),
        throwsA(isA<InvalidDocumentException>()),
      );
    });
  });

  group('DocumentContentEditor.updateParagraphAlignment', () {
    test('sets alignment and updates only updatedAt and the paragraph', () {
      final original = _document();

      final updated = _editor().updateParagraphAlignment(
        original,
        paragraphId: 'p-1',
        alignment: ParagraphAlignment.end,
      );

      final edited = updated.sections.first.blocks[0] as ParagraphBlock;
      expect(edited.alignment, ParagraphAlignment.end);
      final originalParagraph =
          original.sections.first.blocks[0] as ParagraphBlock;
      expect(edited.runs, originalParagraph.runs);
      expect(
        updated.sections.first.blocks[1],
        original.sections.first.blocks[1],
      );
      expect(updated.metadata.updatedAt, _editedAt);
      expect(updated.metadata.title, original.metadata.title);
      expect(updated.provenance, original.provenance);
      expect(updated.pages, original.pages);
    });

    test('throws for a missing paragraph id', () {
      expect(
        () => _editor().updateParagraphAlignment(
          _document(),
          paragraphId: 'p-missing',
          alignment: ParagraphAlignment.center,
        ),
        throwsA(isA<InvalidDocumentException>()),
      );
    });
  });
}
