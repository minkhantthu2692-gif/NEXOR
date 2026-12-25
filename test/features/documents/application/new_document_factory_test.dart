import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/application/new_document_factory.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';

void main() {
  group('NewDocumentFactory', () {
    test('creates a valid empty created document with a trimmed title', () {
      final now = DateTime.utc(2026, 12, 25, 9, 30);
      final factory = NewDocumentFactory(
        clock: () => now,
        idGenerator: (_) => 'doc-test',
      );

      final document = factory.create(title: '  Meeting notes  ');

      expect(document.id, 'doc-test');
      expect(document.metadata.title, 'Meeting notes');
      expect(document.metadata.authors, isEmpty);
      expect(document.metadata.createdAt, now);
      expect(document.metadata.updatedAt, now);
      expect(document.provenance.source, DocumentSourceType.created);
      expect(document.provenance.sourceFileName, isNull);
      expect(document.provenance.importedAt, isNull);
      expect(document.pages, isEmpty);
      expect(document.sections, hasLength(1));
      expect(document.sections.single.id, 'section-1');
      expect(document.sections.single.blocks, isEmpty);
    });

    test('normalizes the clock to UTC before building the document', () {
      final localTime = DateTime(2026, 12, 25, 9, 30);
      DateTime? idTimestamp;
      final factory = NewDocumentFactory(
        clock: () => localTime,
        idGenerator: (timestamp) {
          idTimestamp = timestamp;
          return 'doc-utc';
        },
      );

      final document = factory.create(title: 'UTC check');

      final expected = localTime.toUtc();
      expect(idTimestamp, expected);
      expect(idTimestamp!.isUtc, isTrue);
      expect(document.metadata.createdAt, expected);
      expect(document.metadata.updatedAt, expected);
    });

    test('rejects blank titles', () {
      final factory = NewDocumentFactory();

      expect(
        () => factory.create(title: ' \t\n '),
        throwsA(isA<InvalidDocumentException>()),
      );
    });

    test('generates unique bounded IDs for the same timestamp', () {
      final now = DateTime.utc(2026, 12, 25, 9, 30);
      final factory = NewDocumentFactory(clock: () => now);
      final ids = <String>{
        for (var index = 0; index < 100; index++)
          factory.create(title: 'Document $index').id,
      };

      expect(ids, hasLength(100));
      for (final id in ids) {
        expect(id, startsWith('doc-'));
        expect(id.length, lessThanOrEqualTo(120));
      }
    });
  });
}
