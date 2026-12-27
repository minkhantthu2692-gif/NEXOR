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

DocumentContentEditor _editor({DocumentParagraphIdGenerator? idGenerator}) {
  return DocumentContentEditor(
    clock: () => _editedAt,
    idGenerator: idGenerator,
  );
}

void main() {
  group('DocumentContentEditor.addParagraph', () {
    test('appends an empty paragraph and preserves the rest', () {
      final original = _document();

      final updated = _editor(
        idGenerator: (_) => 'p-new',
      ).addParagraph(original, sectionId: 'sec-1');

      expect(updated.id, original.id);
      expect(updated.metadata.title, original.metadata.title);
      expect(updated.metadata.authors, original.metadata.authors);
      expect(updated.metadata.createdAt, original.metadata.createdAt);
      expect(updated.metadata.updatedAt, _editedAt);
      expect(updated.provenance, original.provenance);
      expect(updated.pages, original.pages);

      final section = updated.sections.first;
      expect(section.id, 'sec-1');
      expect(section.title, 'Introduction');
      expect(section.blocks, hasLength(3));
      expect(section.blocks[0], original.sections.first.blocks[0]);
      expect(section.blocks[1], original.sections.first.blocks[1]);
      final added = section.blocks[2] as ParagraphBlock;
      expect(added.id, 'p-new');
      expect(added.runs, isEmpty);
      expect(added.alignment, ParagraphAlignment.start);
      expect(added.pageId, isNull);
      expect(updated.sections[1], original.sections[1]);
      expect(original.sections.first.blocks, hasLength(2));
    });

    test('adds the first paragraph to an empty section', () {
      final original = _document().copyWith(
        sections: <DocumentSection>[
          DocumentSection(id: 'sec-empty', blocks: const <DocumentBlock>[]),
        ],
      );

      final updated = _editor(
        idGenerator: (_) => 'p-first',
      ).addParagraph(original, sectionId: 'sec-empty');

      final added = updated.sections.single.blocks.single as ParagraphBlock;
      expect(added.id, 'p-first');
      expect(added.runs, isEmpty);
      expect(updated.metadata.updatedAt, _editedAt);
      expect(original.sections.single.blocks, isEmpty);
    });

    test('passes the edit timestamp to the id generator', () {
      DateTime? generatedAt;

      final updated = _editor(
        idGenerator: (timestamp) {
          generatedAt = timestamp;
          return 'p-new';
        },
      ).addParagraph(_document(), sectionId: 'sec-1');

      expect(generatedAt, _editedAt);
      expect(updated.metadata.updatedAt, _editedAt);
    });

    test('generates unique paragraph ids by default', () {
      final editor = _editor();
      var document = _document();
      final originalBlockCount = document.sections.first.blocks.length;
      for (var i = 0; i < 10; i++) {
        document = editor.addParagraph(document, sectionId: 'sec-1');
      }

      final addedIds = document.sections.first.blocks
          .skip(originalBlockCount)
          .map((block) => block.id)
          .toSet();
      expect(addedIds, hasLength(10));
      expect(
        addedIds.every((id) => id.startsWith('paragraph-')),
        isTrue,
      );
    });

    test('rejects blank, missing, duplicate, and blank generated ids', () {
      final editor = _editor(idGenerator: (_) => 'p-new');
      expect(
        () => editor.addParagraph(_document(), sectionId: '  '),
        throwsA(isA<InvalidDocumentException>()),
      );
      expect(
        () => editor.addParagraph(_document(), sectionId: 'sec-missing'),
        throwsA(
          isA<InvalidDocumentException>().having(
            (error) => error.reason,
            'reason',
            contains('sec-missing'),
          ),
        ),
      );
      expect(
        () => _editor(
          idGenerator: (_) => 'p-2',
        ).addParagraph(_document(), sectionId: 'sec-1'),
        throwsA(
          isA<InvalidDocumentException>().having(
            (error) => error.reason,
            'reason',
            contains('duplicate paragraph id'),
          ),
        ),
      );
      expect(
        () => _editor(
          idGenerator: (_) => '  ',
        ).addParagraph(_document(), sectionId: 'sec-1'),
        throwsA(isA<InvalidDocumentException>()),
      );
    });
  });

  group('DocumentContentEditor.removeParagraph', () {
    test('removes only the chosen paragraph and updates only updatedAt', () {
      final original = _document();

      final updated = _editor().removeParagraph(
        original,
        paragraphId: 'p-1',
      );

      expect(updated.id, original.id);
      expect(updated.metadata.title, original.metadata.title);
      expect(updated.metadata.authors, original.metadata.authors);
      expect(updated.metadata.createdAt, original.metadata.createdAt);
      expect(updated.metadata.updatedAt, _editedAt);
      expect(updated.provenance, original.provenance);
      expect(updated.pages, original.pages);

      final section = updated.sections.first;
      expect(section.id, 'sec-1');
      expect(section.title, 'Introduction');
      expect(section.blocks, hasLength(1));
      expect(section.blocks.single, original.sections.first.blocks[1]);
      expect(updated.sections[1], original.sections[1]);
      expect(original.sections.first.blocks, hasLength(2));
    });

    test('keeps a section when its last paragraph is removed', () {
      final original = _document();

      final updated = _editor().removeParagraph(
        original,
        paragraphId: 'p-3',
      );

      expect(updated.sections, hasLength(2));
      expect(updated.sections[1].id, 'sec-2');
      expect(updated.sections[1].title, isNull);
      expect(updated.sections[1].blocks, isEmpty);
      expect(updated.sections.first, original.sections.first);
      expect(updated.metadata.updatedAt, _editedAt);
    });

    test('rejects blank or missing paragraph ids', () {
      final editor = _editor();
      expect(
        () => editor.removeParagraph(_document(), paragraphId: '  '),
        throwsA(isA<InvalidDocumentException>()),
      );
      expect(
        () => editor.removeParagraph(_document(), paragraphId: 'p-missing'),
        throwsA(
          isA<InvalidDocumentException>().having(
            (error) => error.reason,
            'reason',
            contains('p-missing'),
          ),
        ),
      );
    });
  });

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
