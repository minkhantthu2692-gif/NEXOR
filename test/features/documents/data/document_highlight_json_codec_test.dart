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

Map<String, Object?> _payload({
  int schemaVersion = 1,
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
    test('encodes and decodes highlights round-trip', () {
      final highlights = <DocumentHighlight>[
        _highlight('block-1'),
        _highlight('block-2'),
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
      expect(DocumentHighlightJsonCodec.currentSchemaVersion, 1);
      expect(payload['documentId'], _documentId);
      expect(payload['highlights'], <Object?>[
        <String, Object?>{'paragraphId': 'block-1'},
        <String, Object?>{'paragraphId': 'block-2'},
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
          jsonEncode(_payload(schemaVersion: 2)),
          documentId: _documentId,
        ),
        throwsA(
          isA<UnsupportedDocumentSchemaException>()
              .having((error) => error.foundVersion, 'foundVersion', 2)
              .having((error) => error.supportedVersion, 'supportedVersion', 1),
        ),
      );
      final stringVersion = _payload()..['schemaVersion'] = '1';
      expect(
        () => _codec.decode(
          jsonEncode(stringVersion),
          documentId: _documentId,
        ),
        _invalid('schemaVersion'),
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

      final duplicate = _payload(
        highlights: <Object?>[
          <String, Object?>{'paragraphId': 'block-1'},
          <String, Object?>{'paragraphId': 'block-1'},
        ],
      );
      expect(
        () => _codec.decode(jsonEncode(duplicate), documentId: _documentId),
        _invalid('duplicate highlight'),
      );
    });

    test('rejects invalid highlight values', () {
      final nonObjectItem = _payload(
        highlights: <Object?>['block-1'],
      );
      expect(
        () => _codec.decode(
          jsonEncode(nonObjectItem),
          documentId: _documentId,
        ),
        _invalid('JSON object'),
      );

      final nonStringParagraph = _payload(
        highlights: <Object?>[
          <String, Object?>{'paragraphId': 7},
        ],
      );
      expect(
        () => _codec.decode(
          jsonEncode(nonStringParagraph),
          documentId: _documentId,
        ),
        _invalid('paragraphId'),
      );

      final blankParagraph = _payload(
        highlights: <Object?>[
          <String, Object?>{'paragraphId': '   '},
        ],
      );
      expect(
        () => _codec.decode(
          jsonEncode(blankParagraph),
          documentId: _documentId,
        ),
        _invalid(),
      );
    });
  });
}
