import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/application/document_renamer.dart';
import 'package:universal_document_studio/features/documents/domain/document.dart';
import 'package:universal_document_studio/features/documents/domain/document_block.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_metadata.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';
import 'package:universal_document_studio/features/documents/domain/document_section.dart';
import 'package:universal_document_studio/features/documents/domain/text_run.dart';

final _createdAt = DateTime.utc(2026, 12, 24, 10, 30);
final _updatedAt = DateTime.utc(2026, 12, 24, 11, 45);
final _importedAt = DateTime.utc(2026, 12, 24, 10, 29, 30);
final _renamedAt = DateTime.utc(2026, 12, 25, 12);

Document _document() {
  return Document(
    id: 'doc-a',
    metadata: DocumentMetadata(
      title: 'Alpha Draft',
      authors: const <String>['Ada Lovelace'],
      createdAt: _createdAt,
      updatedAt: _updatedAt,
    ),
    provenance: DocumentProvenance(
      source: DocumentSourceType.imported,
      sourceFileName: 'source-doc-a.pdf',
      importedAt: _importedAt,
    ),
    sections: <DocumentSection>[
      DocumentSection(
        id: 'section-1',
        blocks: <DocumentBlock>[
          ParagraphBlock(
            id: 'block-1',
            runs: <TextRun>[TextRun(text: 'Body text')],
          ),
        ],
      ),
    ],
  );
}

void main() {
  test('trims the title, advances updatedAt, and preserves other data', () {
    final renamer = DocumentRenamer(clock: () => _renamedAt);
    final original = _document();

    final renamed = renamer.rename(original, title: '  Revised Title  ');

    expect(renamed.id, original.id);
    expect(renamed.metadata.title, 'Revised Title');
    expect(renamed.metadata.authors, original.metadata.authors);
    expect(renamed.metadata.createdAt, original.metadata.createdAt);
    expect(renamed.metadata.updatedAt, _renamedAt);
    expect(renamed.provenance, original.provenance);
    expect(renamed.pages, original.pages);
    expect(renamed.sections, original.sections);
  });

  test('rejects blank and whitespace-only titles without using the clock', () {
    var clockCalls = 0;
    final renamer = DocumentRenamer(
      clock: () {
        clockCalls++;
        return _renamedAt;
      },
    );

    for (final title in <String>['', '   ', '\n\t']) {
      expect(
        () => renamer.rename(_document(), title: title),
        throwsA(isA<InvalidDocumentException>()),
      );
    }
    expect(clockCalls, 0);
  });

  test('stores updatedAt as UTC', () {
    final localClock = DateTime(2026, 12, 25, 12);
    final renamer = DocumentRenamer(clock: () => localClock);

    final renamed = renamer.rename(_document(), title: 'Revised Title');

    expect(renamed.metadata.updatedAt.isUtc, isTrue);
    expect(renamed.metadata.updatedAt, localClock.toUtc());
  });

  test('rejects a clock earlier than the document creation time', () {
    final renamer = DocumentRenamer(
      clock: () => DateTime.utc(2026, 12, 24, 10, 29),
    );

    expect(
      () => renamer.rename(_document(), title: 'Revised Title'),
      throwsA(isA<InvalidDocumentException>()),
    );
  });
}
