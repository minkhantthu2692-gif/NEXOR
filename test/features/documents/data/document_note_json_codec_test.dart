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
  String id = 'note-1',
  String paragraphId = 'block-1',
  String text = 'Check this figure',
}) {
  return DocumentNote(
    id: id,
    paragraphId: paragraphId,
    text: text,
    createdAt: _createdAt,
    updatedAt: _updatedAt,
  );
}

Map<String, Object?> _noteJson({
  String id = 'note-1',
  String paragraphId = 'block-1',
  String text = 'Check this figure',
  String createdAt = '2026-12-26T09:00:00.000Z',
  String updatedAt = '2026-12-26T10:00:00.000Z',
}) {
  return <String, Object?>{
    'id': id,
    'paragraphId': paragraphId,
    'text': text,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
}

Map<String, Object?> _payload({
  int schemaVersion = 2,
  String documentId = _documentId,
  List<Map<String, Object?>>? notes,
}) {
  return <String, Object?>{
    'schemaVersion': schemaVersion,
    'documentId': documentId,
    'notes': notes ?? <Map<String, Object?>>[_noteJson()],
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
    test('encodes and decodes version 2 notes round-trip', () {
      final notes = <DocumentNote>[
        _note(),
        _note(id: 'note-2', text: 'Second note'),
        _note(id: 'note-3', paragraphId: 'block-2', text: 'Other paragraph'),
      ];

      final encoded = _codec.encode(documentId: _documentId, notes: notes);
      final payload = jsonDecode(encoded) as Map<String, Object?>;

      expect(
        payload['schemaVersion'],
        DocumentNoteJsonCodec.currentSchemaVersion,
      );
      expect(DocumentNoteJsonCodec.currentSchemaVersion, 2);
      expect(payload['documentId'], _documentId);
      expect(payload['notes'], hasLength(3));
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
        _invalidNotePayload('schemaVersion'),
      );
    });

    test('rejects unknown and missing fields in version 2 payloads', () {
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
          <String, Object?>{..._noteJson(), 'color': 'yellow'},
        ],
      );
      expect(
        () => _codec.decode(
          jsonEncode(noteWithUnknownField),
          documentId: _documentId,
        ),
        _invalidNotePayload('color'),
      );

      final missingId = _payload(
        notes: <Map<String, Object?>>[
          _noteJson()..remove('id'),
        ],
      );
      expect(
        () => _codec.decode(
          jsonEncode(missingId),
          documentId: _documentId,
        ),
        _invalidNotePayload('id'),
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

    test('rejects notes for a different document and duplicate note ids', () {
      expect(
        () => _codec.decode(
          jsonEncode(_payload(documentId: 'doc-2')),
          documentId: _documentId,
        ),
        _invalidNotePayload('different document'),
      );

      final duplicate = _payload(
        notes: <Map<String, Object?>>[
          _noteJson(
            id: 'note-1',
            text: 'First',
          ),
          _noteJson(
            id: 'note-1',
            text: 'Second',
          ),
        ],
      );
      expect(
        () => _codec.decode(jsonEncode(duplicate), documentId: _documentId),
        _invalidNotePayload('duplicate note id'),
      );
    });

    test('rejects invalid note values in version 2 payloads', () {
      Map<String, Object?> payloadWith(Map<String, Object?> note) {
        return _payload(notes: <Map<String, Object?>>[note]);
      }

      expect(
        () => _codec.decode(
          jsonEncode(payloadWith(_noteJson(text: ' '))),
          documentId: _documentId,
        ),
        _invalidNotePayload(),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            payloadWith(_noteJson(createdAt: '2026-12-26T09:00:00')),
          ),
          documentId: _documentId,
        ),
        _invalidNotePayload('UTC'),
      );
      expect(
        () => _codec.decode(
          jsonEncode(
            payloadWith(_noteJson(updatedAt: '2026-12-26T08:00:00.000Z')),
          ),
          documentId: _documentId,
        ),
        _invalidNotePayload(),
      );
      final numericId = payloadWith(_noteJson())..['notes'] = null;
      numericId['notes'] = <Map<String, Object?>>[
        <String, Object?>{
          ..._noteJson(),
          'id': 7,
        },
      ];
      expect(
        () => _codec.decode(
          jsonEncode(numericId),
          documentId: _documentId,
        ),
        _invalidNotePayload('id'),
      );
    });

    test('decodes version 1 notes using the paragraph id as the note id', () {
      final legacy = <String, Object?>{
        'schemaVersion': 1,
        'documentId': _documentId,
        'notes': <Map<String, Object?>>[
          <String, Object?>{
            'paragraphId': 'block-1',
            'text': 'Legacy note',
            'createdAt': _createdAt.toIso8601String(),
            'updatedAt': _updatedAt.toIso8601String(),
          },
        ],
      };

      final decoded =
          _codec.decode(jsonEncode(legacy), documentId: _documentId);

      expect(
        decoded,
        <DocumentNote>[
          DocumentNote(
            id: 'block-1',
            paragraphId: 'block-1',
            text: 'Legacy note',
            createdAt: _createdAt,
            updatedAt: _updatedAt,
          ),
        ],
      );
    });

    test('keeps version 1 strictness for duplicate paragraphs and fields', () {
      final duplicate = <String, Object?>{
        'schemaVersion': 1,
        'documentId': _documentId,
        'notes': <Map<String, Object?>>[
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
      };
      expect(
        () => _codec.decode(jsonEncode(duplicate), documentId: _documentId),
        _invalidNotePayload('duplicate note for paragraph'),
      );

      final withId = <String, Object?>{
        'schemaVersion': 1,
        'documentId': _documentId,
        'notes': <Map<String, Object?>>[
          <String, Object?>{..._noteJson()},
        ],
      };
      expect(
        () => _codec.decode(jsonEncode(withId), documentId: _documentId),
        _invalidNotePayload('unknown field "id"'),
      );
    });
  });
}
