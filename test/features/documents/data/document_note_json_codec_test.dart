import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/data/document_note_json_codec.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_note.dart';

const _codec = DocumentNoteJsonCodec();
final _createdAt = DateTime.utc(2026, 12, 26, 9);
final _updatedAt = DateTime.utc(2026, 12, 26, 10);
const _documentId = 'doc-1';

DocumentNote _note({
  String paragraphId = 'block-1',
  String text = 'Check this figure',
}) {
  return DocumentNote(
    paragraphId: paragraphId,
    text: text,
    createdAt: _createdAt,
    updatedAt: _updatedAt,
  );
}

Map<String, Object?> _payload({
  int schemaVersion = 1,
  String documentId = _documentId,
  List<Map<String, Object?>>? notes,
}) {
  return <String, Object?>{
    'schemaVersion': schemaVersion,
    'documentId': documentId,
    'notes': notes ??
        <Map<String, Object?>>[
          <String, Object?>{
            'paragraphId': 'block-1',
            'text': 'Check this figure',
            'createdAt': _createdAt.toIso8601String(),
            'updatedAt': _updatedAt.toIso8601String(),
          },
        ],
  };
}

Matcher _invalidNotePayload([String? fragment]) {
  return throwsA(
    isA<InvalidDocumentException>().having(
      (error) => error.message,
      'message',
      fragment == null ? isNotEmpty : contains(fragment),
    ),
  );
}

void main() {
  group('DocumentNoteJsonCodec', () {
    test('encodes and decodes notes round-trip', () {
      final notes = <DocumentNote>[
        _note(),
        _note(paragraphId: 'block-2', text: 'Second note'),
      ];

      final encoded = _codec.encode(documentId: _documentId, notes: notes);
      final payload = jsonDecode(encoded) as Map<String, Object?>;

      expect(
        payload['schemaVersion'],
        DocumentNoteJsonCodec.currentSchemaVersion,
      );
      expect(payload['documentId'], _documentId);
      expect(payload['notes'], hasLength(2));
      final decoded = _codec.decode(encoded, documentId: _documentId);
      expect(decoded, notes);
    });

    test('encodes an empty note list', () {
      final encoded = _codec.encode(
        documentId: _documentId,
        notes: const <DocumentNote>[],
      );

      expect(_codec.decode(encoded, documentId: _documentId), isEmpty);
    });

    test('rejects a blank documentId on encode', () {
      expect(
        () => _codec.encode(
          documentId: '   ',
          notes: const <DocumentNote>[],
        ),
        throwsA(isA<InvalidDocumentException>()),
      );
    });

    test('rejects malformed JSON and unsupported schema versions', () {
      expect(
        () => _codec.decode('{', documentId: _documentId),
        throwsA(isA<InvalidDocumentException>()),
      );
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
        _invalidNotePayload('schemaVersion'),
      );
    });

    test('rejects unknown and missing fields', () {
      final withUnknownField = _payload()..['extra'] = true;

      expect(
        () => _codec.decode(
          jsonEncode(withUnknownField),
          documentId: _documentId,
        ),
        _invalidNotePayload('extra'),
      );

      final noteWithUnknownField = _payload(
        notes: <Map<String, Object?>>[
          <String, Object?>{
            'paragraphId': 'block-1',
            'text': 'Note',
            'createdAt': _createdAt.toIso8601String(),
            'updatedAt': _updatedAt.toIso8601String(),
            'color': 'yellow',
          },
        ],
      );
      expect(
        () => _codec.decode(
          jsonEncode(noteWithUnknownField),
          documentId: _documentId,
        ),
        _invalidNotePayload('color'),
      );

      final missingNotes = _payload()..remove('notes');
      expect(
        () => _codec.decode(
          jsonEncode(missingNotes),
          documentId: _documentId,
        ),
        _invalidNotePayload('notes'),
      );
    });

    test('rejects notes for a different document and duplicate paragraphs', () {
      expect(
        () => _codec.decode(
          jsonEncode(_payload(documentId: 'doc-2')),
          documentId: _documentId,
        ),
        _invalidNotePayload('different document'),
      );

      final duplicate = _payload(
        notes: <Map<String, Object?>>[
          <String, Object?>{
            'paragraphId': 'block-1',
            'text': 'First',
            'createdAt': _createdAt.toIso8601String(),
            'updatedAt': _updatedAt.toIso8601String(),
          },
          <String, Object?>{
            'paragraphId': 'block-1',
            'text': 'Second',
            'createdAt': _createdAt.toIso8601String(),
            'updatedAt': _updatedAt.toIso8601String(),
          },
        ],
      );
      expect(
        () => _codec.decode(jsonEncode(duplicate), documentId: _documentId),
        _invalidNotePayload('duplicate note'),
      );
    });

    test('rejects invalid note values', () {
      Map<String, Object?> strPayload(List<Map<String, Object?>> notes) {
        return _payload(notes: notes);
      }

      expect(
        () => _codec.decode(
          jsonEncode(
            strPayload(<Map<String, Object?>>[
              <String, Object?>{
                'paragraphId': 'block-1',
                'text': ' ',
                'createdAt': _createdAt.toIso8601String(),
                'updatedAt': _updatedAt.toIso8601String(),
              },
            ]),
          ),
          documentId: _documentId,
        ),
        _invalidNotePayload(),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            strPayload(<Map<String, Object?>>[
              <String, Object?>{
                'paragraphId': 'block-1',
                'text': 'Note',
                'createdAt': '2026-12-26T09:00:00',
                'updatedAt': _updatedAt.toIso8601String(),
              },
            ]),
          ),
          documentId: _documentId,
        ),
        _invalidNotePayload('UTC'),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            strPayload(<Map<String, Object?>>[
              <String, Object?>{
                'paragraphId': 'block-1',
                'text': 'Note',
                'createdAt': _createdAt.toIso8601String(),
                'updatedAt': '2026-12-26T08:00:00.000Z',
              },
            ]),
          ),
          documentId: _documentId,
        ),
        _invalidNotePayload(),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            strPayload(<Map<String, Object?>>[
              <String, Object?>{
                'paragraphId': 7,
                'text': 'Note',
                'createdAt': _createdAt.toIso8601String(),
                'updatedAt': _updatedAt.toIso8601String(),
              },
            ]),
          ),
          documentId: _documentId,
        ),
        _invalidNotePayload('paragraphId'),
      );
    });
  });
}
