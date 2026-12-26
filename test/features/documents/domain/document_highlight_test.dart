import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_highlight.dart';

Matcher _invalid([String? fragment]) {
  return throwsA(
    isA<InvalidDocumentException>().having(
      (error) => error.message,
      'message',
      fragment == null ? isNotEmpty : contains(fragment),
    ),
  );
}

void main() {
  group('DocumentHighlight', () {
    test('exposes value equality for a whole-paragraph highlight', () {
      final highlight = DocumentHighlight(paragraphId: 'block-1');

      expect(highlight.paragraphId, 'block-1');
      expect(highlight.start, isNull);
      expect(highlight.end, isNull);
      expect(highlight.isRange, isFalse);
      expect(highlight, DocumentHighlight(paragraphId: 'block-1'));
      expect(
        highlight.hashCode,
        DocumentHighlight(paragraphId: 'block-1').hashCode,
      );
      expect(highlight, isNot(DocumentHighlight(paragraphId: 'block-2')));
      expect(highlight.toString(), contains('block-1'));
      expect(highlight.toString(), isNot(contains('start')));
    });

    test('stores a text range and includes it in equality', () {
      final range = DocumentHighlight(
        paragraphId: 'block-1',
        start: 2,
        end: 7,
      );

      expect(range.isRange, isTrue);
      expect(range.start, 2);
      expect(range.end, 7);
      expect(
        range,
        DocumentHighlight(paragraphId: 'block-1', start: 2, end: 7),
      );
      expect(
        range.hashCode,
        DocumentHighlight(paragraphId: 'block-1', start: 2, end: 7).hashCode,
      );
      expect(
        range,
        isNot(DocumentHighlight(paragraphId: 'block-1', start: 2, end: 8)),
      );
      expect(range, isNot(DocumentHighlight(paragraphId: 'block-1')));
      expect(
        DocumentHighlight(paragraphId: 'block-1'),
        isNot(range),
      );
      expect(range.toString(), contains('start: 2'));
    });

    test('rejects a blank paragraph id', () {
      expect(
        () => DocumentHighlight(paragraphId: '   '),
        _invalid('paragraphId'),
      );
      expect(
        () => DocumentHighlight(paragraphId: '   ', start: 0, end: 1),
        _invalid('paragraphId'),
      );
    });

    test('rejects invalid text ranges', () {
      expect(
        () => DocumentHighlight(paragraphId: 'block-1', start: 0),
        _invalid('both'),
      );
      expect(
        () => DocumentHighlight(paragraphId: 'block-1', end: 3),
        _invalid('both'),
      );
      expect(
        () => DocumentHighlight(paragraphId: 'block-1', start: -1, end: 3),
        _invalid('start'),
      );
      expect(
        () => DocumentHighlight(paragraphId: 'block-1', start: 3, end: 3),
        _invalid('greater'),
      );
      expect(
        () => DocumentHighlight(paragraphId: 'block-1', start: 4, end: 3),
        _invalid('greater'),
      );
    });
  });
}
