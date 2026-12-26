import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/domain/document.dart';
import 'package:universal_document_studio/features/documents/domain/document_block.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_metadata.dart';
import 'package:universal_document_studio/features/documents/domain/document_page.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';
import 'package:universal_document_studio/features/documents/domain/document_section.dart';
import 'package:universal_document_studio/features/documents/domain/paragraph_alignment.dart';
import 'package:universal_document_studio/features/documents/domain/text_run.dart';

void main() {
  final createdAt = DateTime.utc(2026, 12, 24, 10, 30);
  final updatedAt = DateTime.utc(2026, 12, 24, 11, 45);
  final importedAt = DateTime.utc(2026, 12, 24, 10, 29, 30);

  DocumentMetadata buildMetadata({
    String title = 'Field Notes',
    List<String> authors = const <String>['Ada Lovelace'],
    DateTime? created,
    DateTime? updated,
  }) {
    return DocumentMetadata(
      title: title,
      authors: authors,
      createdAt: created ?? createdAt,
      updatedAt: updated ?? updatedAt,
    );
  }

  DocumentProvenance buildCreatedProvenance() {
    return DocumentProvenance(source: DocumentSourceType.created);
  }

  DocumentSection buildSection({
    String id = 'sec-1',
    String? title,
    List<DocumentBlock> blocks = const <DocumentBlock>[],
  }) {
    return DocumentSection(id: id, title: title, blocks: blocks);
  }

  Document buildDocument({
    String id = 'doc-1',
    List<DocumentPage> pages = const <DocumentPage>[],
    List<DocumentSection>? sections,
  }) {
    return Document(
      id: id,
      metadata: buildMetadata(),
      provenance: buildCreatedProvenance(),
      pages: pages,
      sections: sections ?? <DocumentSection>[buildSection()],
    );
  }

  Matcher throwsInvalidDocument() {
    return throwsA(isA<InvalidDocumentException>());
  }

  group('TextRun', () {
    test('rejects empty text', () {
      expect(() => TextRun(text: ''), throwsInvalidDocument());
    });

    test('accepts whitespace-only text', () {
      final run = TextRun(text: ' \n\t ');

      expect(run.text, ' \n\t ');
    });

    test('uses value equality and hash codes', () {
      final a = TextRun(text: 'Hello');
      final b = TextRun(text: 'Hello');
      final c = TextRun(text: 'Hello!');

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect({a, b, c}, hasLength(2));
    });
  });

  group('DocumentMetadata', () {
    test('exposes authors as an unmodifiable copy', () {
      final authors = <String>['Ada Lovelace'];
      final metadata = buildMetadata(authors: authors);

      authors.add('Grace Hopper');

      expect(metadata.authors, ['Ada Lovelace']);
      expect(
        () => metadata.authors.add('Katherine Johnson'),
        throwsA(anything),
      );
    });

    test('rejects a blank title and blank author names', () {
      expect(
        () => buildMetadata(title: '   '),
        throwsInvalidDocument(),
      );
      expect(
        () => buildMetadata(authors: <String>['Ada', '  ']),
        throwsInvalidDocument(),
      );
    });

    test('rejects non-UTC timestamps', () {
      final localCreated = DateTime(2026, 12, 24, 10, 30);
      final localUpdated = DateTime(2026, 12, 24, 11, 45);

      expect(
        () => buildMetadata(created: localCreated),
        throwsInvalidDocument(),
      );
      expect(
        () => buildMetadata(updated: localUpdated),
        throwsInvalidDocument(),
      );
    });

    test('rejects updatedAt before createdAt and allows equality', () {
      expect(
        () => buildMetadata(
          created: updatedAt,
          updated: createdAt,
        ),
        throwsInvalidDocument(),
      );

      final metadata = buildMetadata(created: createdAt, updated: createdAt);

      expect(metadata.updatedAt, metadata.createdAt);
    });

    test('copyWith replaces only the provided fields', () {
      final original = buildMetadata();
      final changedAuthors = <String>['Grace Hopper'];

      final updated = original.copyWith(
        title: 'Revised Notes',
        authors: changedAuthors,
      );

      expect(updated.title, 'Revised Notes');
      expect(updated.authors, changedAuthors);
      expect(updated.createdAt, original.createdAt);
      expect(updated.updatedAt, original.updatedAt);
    });

    test('uses value equality and hash codes', () {
      final a = buildMetadata(authors: <String>['Ada', 'Grace']);
      final b = buildMetadata(authors: <String>['Ada', 'Grace']);
      final c = buildMetadata(authors: <String>['Ada']);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect({a, b, c}, hasLength(2));
    });
  });

  group('DocumentProvenance', () {
    test('allows created documents without source metadata', () {
      final provenance = buildCreatedProvenance();

      expect(provenance.source, DocumentSourceType.created);
      expect(provenance.sourceFileName, isNull);
      expect(provenance.importedAt, isNull);
    });

    test('rejects source metadata on created documents', () {
      expect(
        () => DocumentProvenance(
          source: DocumentSourceType.created,
          sourceFileName: 'draft.pdf',
        ),
        throwsInvalidDocument(),
      );
      expect(
        () => DocumentProvenance(
          source: DocumentSourceType.created,
          importedAt: importedAt,
        ),
        throwsInvalidDocument(),
      );
    });

    test('requires importedAt for non-created sources', () {
      for (final source in <DocumentSourceType>[
        DocumentSourceType.imported,
        DocumentSourceType.scanned,
        DocumentSourceType.derived,
      ]) {
        expect(
          () => DocumentProvenance(source: source),
          throwsInvalidDocument(),
          reason: source.name,
        );
        expect(
          DocumentProvenance(source: source, importedAt: importedAt).source,
          source,
        );
      }
    });

    test('rejects non-UTC importedAt', () {
      expect(
        () => DocumentProvenance(
          source: DocumentSourceType.imported,
          importedAt: DateTime(2026, 12, 24, 10, 29),
        ),
        throwsInvalidDocument(),
      );
    });

    test('validates sourceFileName', () {
      for (final invalid in <String>[
        '',
        '   ',
        '.',
        '..',
        ' . ',
        'folder/report.pdf',
        'folder\\report.pdf',
        'report\u0000.pdf',
      ]) {
        expect(
          () => DocumentProvenance(
            source: DocumentSourceType.imported,
            sourceFileName: invalid,
            importedAt: importedAt,
          ),
          throwsInvalidDocument(),
          reason: invalid,
        );
      }

      for (final valid in <String>['report.pdf', 'résumé.docx']) {
        final provenance = DocumentProvenance(
          source: DocumentSourceType.imported,
          sourceFileName: valid,
          importedAt: importedAt,
        );
        expect(provenance.sourceFileName, valid);
      }
    });

    test('uses value equality and hash codes', () {
      final a = DocumentProvenance(
        source: DocumentSourceType.imported,
        sourceFileName: 'report.pdf',
        importedAt: importedAt,
      );
      final b = DocumentProvenance(
        source: DocumentSourceType.imported,
        sourceFileName: 'report.pdf',
        importedAt: importedAt,
      );
      final c = DocumentProvenance(
        source: DocumentSourceType.imported,
        sourceFileName: 'other.pdf',
        importedAt: importedAt,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect({a, b, c}, hasLength(2));
    });
  });

  group('DocumentPage', () {
    test('validates identifiers and labels', () {
      expect(
        () => DocumentPage(id: ' '),
        throwsInvalidDocument(),
      );
      expect(
        () => DocumentPage(id: 'page-1', label: '  '),
        throwsInvalidDocument(),
      );

      final page = DocumentPage(id: 'page-1', label: 'Cover');

      expect(page.id, 'page-1');
      expect(page.label, 'Cover');
    });

    test('uses value equality and hash codes', () {
      final a = DocumentPage(id: 'page-1', label: 'Cover');
      final b = DocumentPage(id: 'page-1', label: 'Cover');
      final c = DocumentPage(id: 'page-1');

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect({a, b, c}, hasLength(2));
    });
  });

  group('ParagraphBlock', () {
    test('exposes runs as an unmodifiable copy and allows empty runs', () {
      final runs = <TextRun>[TextRun(text: 'Hello')];
      final block = ParagraphBlock(id: 'p-1', runs: runs);

      runs.add(TextRun(text: ' World'));

      expect(block.runs, [TextRun(text: 'Hello')]);
      expect(() => block.runs.add(TextRun(text: '!')), throwsA(anything));
      expect(
        ParagraphBlock(id: 'p-2', runs: const <TextRun>[]).runs,
        isEmpty,
      );
    });

    test('validates ids and page references', () {
      expect(
        () => ParagraphBlock(
          id: ' ',
          runs: <TextRun>[TextRun(text: 'Hello')],
        ),
        throwsInvalidDocument(),
      );
      expect(
        () => ParagraphBlock(id: 'p-1', runs: const <TextRun>[], pageId: ' '),
        throwsInvalidDocument(),
      );
    });

    test('uses value equality and hash codes for deep runs', () {
      final a = ParagraphBlock(
        id: 'p-1',
        pageId: 'page-1',
        runs: <TextRun>[TextRun(text: 'Hello'), TextRun(text: ' World')],
      );
      final b = ParagraphBlock(
        id: 'p-1',
        pageId: 'page-1',
        runs: <TextRun>[TextRun(text: 'Hello'), TextRun(text: ' World')],
      );
      final c = ParagraphBlock(
        id: 'p-1',
        pageId: 'page-1',
        runs: <TextRun>[TextRun(text: 'Hello')],
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect({a, b, c}, hasLength(2));
    });

    test('defaults alignment to start and compares alignment by value', () {
      final defaultBlock = ParagraphBlock(
        id: 'p-1',
        runs: <TextRun>[TextRun(text: 'Hello')],
      );
      final centered = ParagraphBlock(
        id: 'p-1',
        runs: <TextRun>[TextRun(text: 'Hello')],
        alignment: ParagraphAlignment.center,
      );
      final centeredCopy = ParagraphBlock(
        id: 'p-1',
        runs: <TextRun>[TextRun(text: 'Hello')],
        alignment: ParagraphAlignment.center,
      );

      expect(defaultBlock.alignment, ParagraphAlignment.start);
      expect(centered, equals(centeredCopy));
      expect(centered.hashCode, equals(centeredCopy.hashCode));
      expect(defaultBlock, isNot(equals(centered)));
      expect(
        {defaultBlock, centered, centeredCopy},
        hasLength(2),
      );
    });

    test('copyWith replaces only the provided paragraph fields', () {
      final original = ParagraphBlock(
        id: 'p-1',
        pageId: 'page-1',
        alignment: ParagraphAlignment.center,
        runs: <TextRun>[TextRun(text: 'Hello')],
      );

      final updated = original.copyWith(
        alignment: ParagraphAlignment.end,
        runs: <TextRun>[TextRun(text: 'Changed')],
      );

      expect(updated.id, 'p-1');
      expect(updated.pageId, 'page-1');
      expect(updated.alignment, ParagraphAlignment.end);
      expect(updated.runs, <TextRun>[TextRun(text: 'Changed')]);
      expect(original.alignment, ParagraphAlignment.center);
    });
  });

  group('DocumentSection', () {
    test('exposes blocks as an unmodifiable copy', () {
      final blocks = <DocumentBlock>[
        ParagraphBlock(id: 'p-1', runs: <TextRun>[TextRun(text: 'Hello')]),
      ];
      final section = DocumentSection(id: 'sec-1', blocks: blocks);

      blocks.add(ParagraphBlock(id: 'p-2', runs: const <TextRun>[]));

      expect(section.blocks, hasLength(1));
      expect(() => section.blocks.clear(), throwsA(anything));
    });

    test('validates identifiers and titles', () {
      expect(
        () => DocumentSection(id: ' ', blocks: const <DocumentBlock>[]),
        throwsInvalidDocument(),
      );
      expect(
        () => DocumentSection(
          id: 'sec-1',
          title: ' ',
          blocks: const <DocumentBlock>[],
        ),
        throwsInvalidDocument(),
      );
    });

    test('uses value equality and hash codes for deep blocks', () {
      ParagraphBlock paragraph(String id, String text) {
        return ParagraphBlock(
          id: id,
          runs: <TextRun>[TextRun(text: text)],
        );
      }

      final a = DocumentSection(
        id: 'sec-1',
        title: 'Introduction',
        blocks: <DocumentBlock>[paragraph('p-1', 'Hello')],
      );
      final b = DocumentSection(
        id: 'sec-1',
        title: 'Introduction',
        blocks: <DocumentBlock>[paragraph('p-1', 'Hello')],
      );
      final c = DocumentSection(
        id: 'sec-1',
        title: 'Introduction',
        blocks: <DocumentBlock>[paragraph('p-1', 'Changed')],
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect({a, b, c}, hasLength(2));
    });
  });

  group('Document', () {
    test('builds a document with pages, sections, and paragraphs', () {
      final document = buildDocument(
        pages: <DocumentPage>[
          DocumentPage(id: 'page-1', label: 'Cover'),
          DocumentPage(id: 'page-2'),
        ],
        sections: <DocumentSection>[
          buildSection(
            title: 'Introduction',
            blocks: <DocumentBlock>[
              ParagraphBlock(
                id: 'p-1',
                pageId: 'page-1',
                runs: <TextRun>[TextRun(text: 'Hello')],
              ),
            ],
          ),
        ],
      );

      expect(document.id, 'doc-1');
      expect(document.pages, hasLength(2));
      expect(document.sections.single.title, 'Introduction');
      expect(
        (document.sections.single.blocks.single as ParagraphBlock).pageId,
        'page-1',
      );
    });

    test('exposes pages and sections as unmodifiable copies', () {
      final pages = <DocumentPage>[DocumentPage(id: 'page-1')];
      final sections = <DocumentSection>[buildSection()];
      final document = buildDocument(pages: pages, sections: sections);

      pages.add(DocumentPage(id: 'page-2'));
      sections.clear();

      expect(document.pages, hasLength(1));
      expect(document.sections, hasLength(1));
      expect(() => document.pages.clear(), throwsA(anything));
      expect(() => document.sections.clear(), throwsA(anything));
    });

    test('rejects a blank document id', () {
      expect(
        () => buildDocument(id: '   '),
        throwsInvalidDocument(),
      );
    });

    test('requires at least one section', () {
      expect(
        () => buildDocument(sections: const <DocumentSection>[]),
        throwsInvalidDocument(),
      );
    });

    test('rejects duplicate page ids', () {
      expect(
        () => buildDocument(
          pages: <DocumentPage>[
            DocumentPage(id: 'page-1'),
            DocumentPage(id: 'page-1'),
          ],
        ),
        throwsInvalidDocument(),
      );
    });

    test('rejects duplicate section ids', () {
      expect(
        () => buildDocument(
          sections: <DocumentSection>[
            buildSection(id: 'sec-1'),
            buildSection(id: 'sec-1'),
          ],
        ),
        throwsInvalidDocument(),
      );
    });

    test('rejects duplicate block ids within and across sections', () {
      ParagraphBlock paragraph(String id) {
        return ParagraphBlock(id: id, runs: const <TextRun>[]);
      }

      expect(
        () => buildDocument(
          sections: <DocumentSection>[
            buildSection(
              id: 'sec-1',
              blocks: <DocumentBlock>[paragraph('p-1'), paragraph('p-1')],
            ),
          ],
        ),
        throwsInvalidDocument(),
      );
      expect(
        () => buildDocument(
          sections: <DocumentSection>[
            buildSection(
              id: 'sec-1',
              blocks: <DocumentBlock>[paragraph('p-1')],
            ),
            buildSection(
              id: 'sec-2',
              blocks: <DocumentBlock>[paragraph('p-1')],
            ),
          ],
        ),
        throwsInvalidDocument(),
      );
    });

    test('rejects paragraphs that reference an unknown page', () {
      expect(
        () => buildDocument(
          pages: <DocumentPage>[DocumentPage(id: 'page-1')],
          sections: <DocumentSection>[
            buildSection(
              blocks: <DocumentBlock>[
                ParagraphBlock(
                  id: 'p-1',
                  pageId: 'page-2',
                  runs: const <TextRun>[],
                ),
              ],
            ),
          ],
        ),
        throwsInvalidDocument(),
      );
    });

    test('copyWith replaces only the provided fields', () {
      final original = buildDocument(
        pages: <DocumentPage>[DocumentPage(id: 'page-1')],
      );
      final replacement = buildSection(id: 'sec-2', title: 'Replacement');

      final updated = original.copyWith(
        id: 'doc-2',
        pages: <DocumentPage>[DocumentPage(id: 'page-2')],
        sections: <DocumentSection>[replacement],
      );

      expect(updated.id, 'doc-2');
      expect(updated.pages.single.id, 'page-2');
      expect(updated.sections.single, replacement);
      expect(updated.metadata, original.metadata);
      expect(updated.provenance, original.provenance);
    });

    test('uses deep value equality and hash codes', () {
      Document buildComparable({String text = 'Hello'}) {
        return buildDocument(
          pages: <DocumentPage>[DocumentPage(id: 'page-1', label: 'Cover')],
          sections: <DocumentSection>[
            buildSection(
              id: 'sec-1',
              title: 'Introduction',
              blocks: <DocumentBlock>[
                ParagraphBlock(
                  id: 'p-1',
                  pageId: 'page-1',
                  runs: <TextRun>[TextRun(text: text)],
                ),
              ],
            ),
          ],
        );
      }

      final a = buildComparable();
      final b = buildComparable();
      final c = buildComparable(text: 'Changed');

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect({a, b, c}, hasLength(2));
    });
  });
}
