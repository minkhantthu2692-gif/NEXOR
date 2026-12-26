import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/application/document_highlight_editor.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_highlight.dart';

DocumentHighlight _highlight(String paragraphId) {
  return DocumentHighlight(paragraphId: paragraphId);
}

DocumentHighlight _range(String paragraphId, int start, int end) {
  return DocumentHighlight(paragraphId: paragraphId, start: start, end: end);
}

Matcher _invalid() => throwsA(isA<InvalidDocumentException>());

void main() {
  group('DocumentHighlightEditor', () {
    const editor = DocumentHighlightEditor();

    test('toggle adds a missing whole-paragraph highlight at the end', () {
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

    test('toggle and contains ignore text-range highlights', () {
      final ranges = <DocumentHighlight>[
        _range('block-1', 0, 4),
        _otherParagraph,
      ];
      final withWhole = editor.toggle(ranges, paragraphId: 'block-1');

      expect(withWhole, <DocumentHighlight>[
        _range('block-1', 0, 4),
        _otherParagraph,
        _highlight('block-1'),
      ]);
      expect(editor.contains(withWhole, 'block-1'), isTrue);
      expect(editor.contains(ranges, 'block-1'), isFalse);

      final withoutWhole = editor.toggle(withWhole, paragraphId: 'block-1');
      expect(withoutWhole, ranges);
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
        _invalid(),
      );
    });

    test('toggleRange adds a new range after existing highlights', () {
      final highlights = editor.toggleRange(
        <DocumentHighlight>[_highlight('block-1')],
        paragraphId: 'block-1',
        start: 2,
        end: 7,
      );

      expect(highlights, <DocumentHighlight>[
        _highlight('block-1'),
        _range('block-1', 2, 7),
      ]);
      expect(
        () => highlights.add(_range('block-1', 0, 1)),
        throwsUnsupportedError,
      );
    });

    test('toggleRange removes only the exact matching range', () {
      final highlights = editor.toggleRange(
        <DocumentHighlight>[
          _range('block-1', 2, 7),
          _range('block-1', 7, 9),
          _range('block-2', 2, 7),
        ],
        paragraphId: 'block-1',
        start: 2,
        end: 7,
      );

      expect(highlights, <DocumentHighlight>[
        _range('block-1', 7, 9),
        _range('block-2', 2, 7),
      ]);
    });

    test('toggleRange adds then removes the same range', () {
      final added = editor.toggleRange(
        const <DocumentHighlight>[],
        paragraphId: 'block-1',
        start: 0,
        end: 3,
      );
      final removed = editor.toggleRange(
        added,
        paragraphId: 'block-1',
        start: 0,
        end: 3,
      );

      expect(added, <DocumentHighlight>[_range('block-1', 0, 3)]);
      expect(removed, isEmpty);
    });

    test('containsRange matches only the same paragraph and offsets', () {
      final highlights = <DocumentHighlight>[_range('block-1', 2, 7)];

      expect(
        editor.containsRange(
          highlights,
          paragraphId: 'block-1',
          start: 2,
          end: 7,
        ),
        isTrue,
      );
      expect(
        editor.containsRange(
          highlights,
          paragraphId: 'block-1',
          start: 2,
          end: 8,
        ),
        isFalse,
      );
      expect(
        editor.containsRange(
          highlights,
          paragraphId: 'block-2',
          start: 2,
          end: 7,
        ),
        isFalse,
      );
      expect(
        editor.containsRange(
          highlights,
          paragraphId: 'block-1',
          start: 2,
          end: 7,
        ),
        isTrue,
      );
      expect(
        editor.containsRange(
          <DocumentHighlight>[_highlight('block-1')],
          paragraphId: 'block-1',
          start: 0,
          end: 1,
        ),
        isFalse,
      );
    });

    test('toggleRange rejects blank paragraph ids and invalid ranges', () {
      expect(
        () => editor.toggleRange(
          const <DocumentHighlight>[],
          paragraphId: '  ',
          start: 0,
          end: 1,
        ),
        _invalid(),
      );
      expect(
        () => editor.toggleRange(
          const <DocumentHighlight>[],
          paragraphId: 'block-1',
          start: -1,
          end: 1,
        ),
        _invalid(),
      );
      expect(
        () => editor.toggleRange(
          const <DocumentHighlight>[],
          paragraphId: 'block-1',
          start: 2,
          end: 2,
        ),
        _invalid(),
      );
    });
  });
}

final DocumentHighlight _otherParagraph = DocumentHighlight(
  paragraphId: 'block-2',
);
