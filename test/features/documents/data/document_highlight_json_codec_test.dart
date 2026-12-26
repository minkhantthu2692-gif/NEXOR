import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/data/document_highlight_json_codec.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_highlight.dart';

const _codec = DocumentHighlightJsonCodec();
const _documentId = 'doc-1';

DocumentHighlight _highlight(String paragraphId) {
  return DocumentHighlight(paragraphId: paragraphId);
}

DocumentHighlight _range(String paragraphId, int start, int end) {
  return DocumentHighlight(paragraphId: paragraphId, start: start, end: end);
}

Map<String, Object?> _payload({
  int schemaVersion = 2,
  String documentId = _documentId,
  List<Object?>? highlights,
}) {
  return <String, Object?>{
    'schemaVersion': schemaVersion,
    'documentId': documentId,
    'highlights': highlights ??
        <Object?>[
          <String, Object?>{'paragraphId': 'block-1'},
        ],
  };
}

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
  group('DocumentHighlightJsonCodec', () {
    test('encodes and decodes whole and range highlights round-trip', () {
      final highlights = <DocumentHighlight>[
        _highlight('block-1'),
        _range('block-1', 2, 7),
        _range('block-2', 0, 4),
      ];

      final encoded = _codec.encode(
        documentId: _documentId,
        highlights: highlights,
      );
      final payload = jsonDecode(encoded) as Map<String, Object?>;

      expect(
        payload['schemaVersion'],
        DocumentHighlightJsonCodec.currentSchemaVersion,
      );
      expect(DocumentHighlightJsonCodec.currentSchemaVersion, 2);
      expect(payload['documentId'], _documentId);
      expect(payload['highlights'], <Object?>[
        <String, Object?>{'paragraphId': 'block-1'},
        <String, Object?>{'paragraphId': 'block-1', 'start': 2, 'end': 7},
        <String, Object?>{'paragraphId': 'block-2', 'start': 0, 'end': 4},
      ]);
      expect(
        _codec.decode(encoded, documentId: _documentId),
        highlights,
      );
    });

    test('encodes an empty highlight list', () {
      final encoded = _codec.encode(
        documentId: _documentId,
        highlights: const <DocumentHighlight>[],
      );

      expect(_codec.decode(encoded, documentId: _documentId), isEmpty);
    });

    test('rejects a blank documentId on encode', () {
      expect(
        () => _codec.encode(
          documentId: '   ',
          highlights: const <DocumentHighlight>[],
        ),
        _invalid('documentId'),
      );
    });

    test('rejects malformed JSON and unsupported schema versions', () {
      expect(() => _codec.decode('{', documentId: _documentId), _invalid());

      expect(
        () => _codec.decode(
          jsonEncode(_payload(schemaVersion: 3)),
          documentId: _documentId,
        ),
        throwsA(
          isA<UnsupportedDocumentSchemaException>()
              .having((error) => error.foundVersion, 'foundVersion', 3)
              .having((error) => error.supportedVersion, 'supportedVersion', 2),
        ),
      );
      final stringVersion = _payload()..['schemaVersion'] = '2';
      expect(
        () => _codec.decode(
          jsonEncode(stringVersion),
          documentId: _documentId,
        ),
        _invalid('schemaVersion'),
      );
    });

    test('decodes version 1 whole-paragraph highlights', () {
      final legacy = _payload(
        schemaVersion: 1,
        highlights: <Object?>[
          <String, Object?>{'paragraphId': 'block-1'},
          <String, Object?>{'paragraphId': 'block-2'},
        ],
      );

      expect(
        _codec.decode(jsonEncode(legacy), documentId: _documentId),
        <DocumentHighlight>[
          _highlight('block-1'),
          _highlight('block-2'),
        ],
      );
    });

    test('keeps version 1 strictness for duplicates and fields', () {
      final duplicate = _payload(
        schemaVersion: 1,
        highlights: <Object?>[
          <String, Object?>{'paragraphId': 'block-1'},
          <String, Object?>{'paragraphId': 'block-1'},
        ],
      );
      expect(
        () => _codec.decode(jsonEncode(duplicate), documentId: _documentId),
        _invalid('duplicate highlight'),
      );

      final withRange = _payload(
        schemaVersion: 1,
        highlights: <Object?>[
          <String, Object?>{
            'paragraphId': 'block-1',
            'start': 0,
            'end': 2,
          },
        ],
      );
      expect(
        () => _codec.decode(jsonEncode(withRange), documentId: _documentId),
        _invalid('unknown field "start"'),
      );
    });

    test('rejects unknown and missing fields', () {
      final unknownTop = _payload()..['extra'] = true;
      expect(
        () => _codec.decode(
          jsonEncode(unknownTop),
          documentId: _documentId,
        ),
        _invalid('extra'),
      );

      final missingHighlights = _payload()..remove('highlights');
      expect(
        () => _codec.decode(
          jsonEncode(missingHighlights),
          documentId: _documentId,
        ),
        _invalid('highlights'),
      );

      final unknownItemField = _payload(
        highlights: <Object?>[
          <String, Object?>{'paragraphId': 'block-1', 'color': 'yellow'},
        ],
      );
      expect(
        () => _codec.decode(
          jsonEncode(unknownItemField),
          documentId: _documentId,
        ),
        _invalid('color'),
      );

      final missingParagraphId = _payload(
        highlights: <Object?>[
          <String, Object?>{},
        ],
      );
      expect(
        () => _codec.decode(
          jsonEncode(missingParagraphId),
          documentId: _documentId,
        ),
        _invalid('paragraphId'),
      );
    });

    test('rejects highlights for a different document and duplicates', () {
      expect(
        () => _codec.decode(
          jsonEncode(_payload(documentId: 'doc-2')),
          documentId: _documentId,
        ),
        _invalid('different document'),
      );

      final duplicateWhole = _payload(
        highlights: <Object?>[
          <String, Object?>{'paragraphId': 'block-1'},
          <String, Object?>{'paragraphId': 'block-1'},
        ],
      );
      expect(
        () => _codec.decode(
          jsonEncode(duplicateWhole),
          documentId: _documentId,
        ),
        _invalid('duplicate highlight'),
      );

      final duplicateRange = _payload(
        highlights: <Object?>[
          <String, Object?>{'paragraphId': 'block-1', 'start': 0, 'end': 4},
          <String, Object?>{'paragraphId': 'block-1', 'start': 0, 'end': 4},
        ],
      );
      expect(
        () => _codec.decode(
          jsonEncode(duplicateRange),
          documentId: _documentId,
        ),
        _invalid('duplicate highlight'),
      );

      final wholeAndRange = _payload(
        highlights: <Object?>[
          <String, Object?>{'paragraphId': 'block-1'},
          <String, Object?>{'paragraphId': 'block-1', 'start': 0, 'end': 4},
          <String, Object?>{'paragraphId': 'block-1', 'start': 4, 'end': 6},
        ],
      );
      expect(
        _codec.decode(jsonEncode(wholeAndRange), documentId: _documentId),
        <DocumentHighlight>[
          _highlight('block-1'),
          _range('block-1', 0, 4),
          _range('block-1', 4, 6),
        ],
      );
    });

    test('rejects invalid highlight values and ranges', () {
      Map<String, Object?> withItem(Object? item) {
        return _payload(highlights: <Object?>[item]);
      }

      expect(
        () => _codec.decode(
          jsonEncode(withItem('block-1')),
          documentId: _documentId,
        ),
        _invalid('JSON object'),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            withItem(<String, Object?>{'paragraphId': 7}),
          ),
          documentId: _documentId,
        ),
        _invalid('paragraphId'),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            withItem(<String, Object?>{'paragraphId': '   '}),
          ),
          documentId: _documentId,
        ),
        _invalid(),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            withItem(<String, Object?>{'paragraphId': 'block-1', 'start': 0}),
          ),
          documentId: _documentId,
        ),
        _invalid('both'),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            withItem(<String, Object?>{
              'paragraphId': 'block-1',
              'start': '0',
              'end': 4,
            }),
          ),
          documentId: _documentId,
        ),
        _invalid('integer'),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            withItem(<String, Object?>{
              'paragraphId': 'block-1',
              'start': 4,
              'end': 4,
            }),
          ),
          documentId: _documentId,
        ),
        _invalid('greater'),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            withItem(<String, Object?>{
              'paragraphId': 'block-1',
              'start': -1,
              'end': 4,
            }),
          ),
          documentId: _documentId,
        ),
        _invalid('start'),
      );
    });
  });
}
