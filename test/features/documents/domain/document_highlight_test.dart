import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_highlight.dart';

void main() {
  group('DocumentHighlight', () {
    test('exposes value equality by paragraph id', () {
      final highlight = DocumentHighlight(paragraphId: 'block-1');

      expect(highlight.paragraphId, 'block-1');
      expect(highlight, DocumentHighlight(paragraphId: 'block-1'));
      expect(
        highlight.hashCode,
        DocumentHighlight(paragraphId: 'block-1').hashCode,
      );
      expect(highlight, isNot(DocumentHighlight(paragraphId: 'block-2')));
      expect(highlight.toString(), contains('block-1'));
    });

    test('rejects a blank paragraph id', () {
      expect(
        () => DocumentHighlight(paragraphId: '   '),
        throwsA(isA<InvalidDocumentException>()),
      );
    });
  });
}
