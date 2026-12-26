import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/application/document_highlight_editor.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_highlight.dart';

DocumentHighlight _highlight(String paragraphId) {
  return DocumentHighlight(paragraphId: paragraphId);
}

void main() {
  group('DocumentHighlightEditor', () {
    const editor = DocumentHighlightEditor();

    test('toggle adds a missing highlight at the end', () {
      final highlights = editor.toggle(
        <DocumentHighlight>[_highlight('block-1')],
        paragraphId: 'block-2',
      );

      expect(highlights, <DocumentHighlight>[
        _highlight('block-1'),
        _highlight('block-2'),
      ]);
      expect(
        () => highlights.add(_highlight('block-3')),
        throwsUnsupportedError,
      );
    });

    test('toggle removes an existing highlight and keeps the others', () {
      final highlights = editor.toggle(
        <DocumentHighlight>[
          _highlight('block-1'),
          _highlight('block-2'),
          _highlight('block-3'),
        ],
        paragraphId: 'block-2',
      );

      expect(highlights, <DocumentHighlight>[
        _highlight('block-1'),
        _highlight('block-3'),
      ]);
    });

    test('toggle adds then removes the same paragraph', () {
      final added = editor.toggle(
        const <DocumentHighlight>[],
        paragraphId: 'block-1',
      );
      final removed = editor.toggle(added, paragraphId: 'block-1');

      expect(added, <DocumentHighlight>[_highlight('block-1')]);
      expect(removed, isEmpty);
    });

    test('contains reports whether a paragraph is highlighted', () {
      final highlights = <DocumentHighlight>[_highlight('block-1')];

      expect(editor.contains(highlights, 'block-1'), isTrue);
      expect(editor.contains(highlights, 'block-2'), isFalse);
      expect(editor.contains(const <DocumentHighlight>[], 'block-1'), isFalse);
    });

    test('toggle rejects a blank paragraph id', () {
      expect(
        () => editor.toggle(const <DocumentHighlight>[], paragraphId: '  '),
        throwsA(isA<InvalidDocumentException>()),
      );
    });
  });
}
