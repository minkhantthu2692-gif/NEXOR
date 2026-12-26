import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/data/document_json_codec.dart';
import 'package:universal_document_studio/features/documents/domain/document.dart';
import 'package:universal_document_studio/features/documents/domain/document_block.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_metadata.dart';
import 'package:universal_document_studio/features/documents/domain/document_page.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';
import 'package:universal_document_studio/features/documents/domain/document_section.dart';
import 'package:universal_document_studio/features/documents/domain/paragraph_alignment.dart';
import 'package:universal_document_studio/features/documents/domain/text_run.dart';

const _codec = DocumentJsonCodec();
final _createdAt = DateTime.utc(2026, 12, 24, 10, 30);
final _updatedAt = DateTime.utc(2026, 12, 24, 11, 45);
final _importedAt = DateTime.utc(2026, 12, 24, 10, 29, 30);

Document _sampleDocument() {
  return Document(
    id: 'doc-1',
    metadata: DocumentMetadata(
      title: 'Field Notes',
      authors: const <String>['Ada Lovelace', 'Grace Hopper'],
      createdAt: _createdAt,
      updatedAt: _updatedAt,
    ),
    provenance: DocumentProvenance(
      source: DocumentSourceType.imported,
      sourceFileName: 'field-notes.pdf',
      importedAt: _importedAt,
    ),
    pages: <DocumentPage>[
      DocumentPage(id: 'page-1', label: 'Cover'),
      DocumentPage(id: 'page-2'),
    ],
    sections: <DocumentSection>[
      DocumentSection(
        id: 'sec-1',
        title: 'Introduction',
        blocks: <DocumentBlock>[
          ParagraphBlock(
            id: 'p-1',
            pageId: 'page-1',
            runs: <TextRun>[
              TextRun(text: 'Hello '),
              TextRun(text: '世界'),
            ],
          ),
          ParagraphBlock(
            id: 'p-2',
            alignment: ParagraphAlignment.center,
            runs: <TextRun>[TextRun(text: 'Second paragraph')],
          ),
        ],
      ),
      DocumentSection(id: 'sec-2', blocks: const <DocumentBlock>[]),
    ],
  );
}

Document _createdDocument() {
  return Document(
    id: 'created-1',
    metadata: DocumentMetadata(
      title: 'Created Document',
      createdAt: _createdAt,
      updatedAt: _createdAt,
    ),
    provenance: DocumentProvenance(source: DocumentSourceType.created),
    sections: <DocumentSection>[
      DocumentSection(
        id: 'sec-1',
        blocks: <DocumentBlock>[
          ParagraphBlock(
            id: 'p-1',
            runs: <TextRun>[TextRun(text: ' \n\t ')],
          ),
          ParagraphBlock(id: 'p-2', runs: const <TextRun>[]),
        ],
      ),
    ],
  );
}

Map<String, Object?> _expectedSampleJson() {
  return <String, Object?>{
    'schemaVersion': 2,
    'id': 'doc-1',
    'metadata': <String, Object?>{
      'title': 'Field Notes',
      'authors': <String>['Ada Lovelace', 'Grace Hopper'],
      'createdAt': '2026-12-24T10:30:00.000Z',
      'updatedAt': '2026-12-24T11:45:00.000Z',
    },
    'provenance': <String, Object?>{
      'sourceType': 'imported',
      'sourceFileName': 'field-notes.pdf',
      'importedAt': '2026-12-24T10:29:30.000Z',
    },
    'pages': <Object?>[
      <String, Object?>{'id': 'page-1', 'label': 'Cover'},
      <String, Object?>{'id': 'page-2'},
    ],
    'sections': <Object?>[
      <String, Object?>{
        'id': 'sec-1',
        'title': 'Introduction',
        'blocks': <Object?>[
          <String, Object?>{
            'type': 'paragraph',
            'id': 'p-1',
            'pageId': 'page-1',
            'runs': <Object?>[
              <String, Object?>{'text': 'Hello '},
              <String, Object?>{'text': '世界'},
            ],
          },
          <String, Object?>{
            'type': 'paragraph',
            'id': 'p-2',
            'alignment': 'center',
            'runs': <Object?>[
              <String, Object?>{'text': 'Second paragraph'},
            ],
          },
        ],
      },
      <String, Object?>{
        'id': 'sec-2',
        'blocks': <Object?>[],
      },
    ],
  };
}

Map<String, Object?> _validPayload() {
  return jsonDecode(_codec.encode(_sampleDocument())) as Map<String, Object?>;
}

Map<String, Object?> _map(Object? value) {
  return value! as Map<String, Object?>;
}

List<Object?> _list(Object? value) {
  return value! as List<Object?>;
}

Map<String, Object?> _metadata(Map<String, Object?> payload) {
  return _map(payload['metadata']);
}

Map<String, Object?> _provenance(Map<String, Object?> payload) {
  return _map(payload['provenance']);
}

Map<String, Object?> _pageAt(Map<String, Object?> payload, int index) {
  return _map(_list(payload['pages'])[index]);
}

Map<String, Object?> _sectionAt(Map<String, Object?> payload, int index) {
  return _map(_list(payload['sections'])[index]);
}

Map<String, Object?> _blockAt(
  Map<String, Object?> payload,
  int sectionIndex,
  int blockIndex,
) {
  return _map(
    _list(_sectionAt(payload, sectionIndex)['blocks'])[blockIndex],
  );
}

Map<String, Object?> _runAt(
  Map<String, Object?> payload,
  int sectionIndex,
  int blockIndex,
  int runIndex,
) {
  return _map(
    _list(_blockAt(payload, sectionIndex, blockIndex)['runs'])[runIndex],
  );
}

void _expectInvalid(
  void Function(Map<String, Object?> payload) mutate, {
  String? messageContains,
  String? reason,
}) {
  final payload = _validPayload();
  mutate(payload);
  final Matcher messageMatcher =
      messageContains == null ? isA<String>() : contains(messageContains);
  expect(
    () => _codec.decode(jsonEncode(payload)),
    throwsA(
      isA<InvalidDocumentException>().having(
        (error) => error.message,
        'message',
        messageMatcher,
      ),
    ),
    reason: reason,
  );
}

void main() {
  group('encoding', () {
    test('toJson matches the current v2 shape and omits absent optional fields',
        () {
      final json = _codec.toJson(_sampleDocument());

      expect(json, equals(_expectedSampleJson()));
      expect(_pageAt(json, 1).containsKey('label'), isFalse);
      expect(_sectionAt(json, 1).containsKey('title'), isFalse);
      expect(_blockAt(json, 0, 1).containsKey('pageId'), isFalse);
      expect(_blockAt(json, 0, 0).containsKey('alignment'), isFalse);
      expect(_blockAt(json, 0, 1).containsKey('alignment'), isTrue);
    });

    test('encode writes JSON with the current schema version', () {
      final raw = _codec.encode(_sampleDocument());
      final decoded = jsonDecode(raw) as Map<String, Object?>;

      expect(DocumentJsonCodec.currentSchemaVersion, 2);
      expect(decoded, equals(_expectedSampleJson()));
    });

    test('encodes each non-default paragraph alignment with a stable name', () {
      for (final alignment in ParagraphAlignment.values) {
        final document = _createdDocument().copyWith(
          sections: <DocumentSection>[
            DocumentSection(
              id: 'sec-1',
              blocks: <DocumentBlock>[
                ParagraphBlock(
                  id: 'p-1',
                  alignment: alignment,
                  runs: <TextRun>[TextRun(text: 'Aligned')],
                ),
              ],
            ),
          ],
        );
        final block = _blockAt(_codec.toJson(document), 0, 0);

        if (alignment == ParagraphAlignment.start) {
          expect(block.containsKey('alignment'), isFalse);
        } else {
          expect(block['alignment'], alignment.name);
        }
      }
    });

    test('encoding a created document omits provenance and empty fields', () {
      final json = _codec.toJson(_createdDocument());

      expect(
        _map(json['provenance']),
        equals(<String, Object?>{'sourceType': 'created'}),
      );
      expect(_list(json['pages']), isEmpty);
      final section = _sectionAt(json, 0);
      expect(section.containsKey('title'), isFalse);
      expect(_blockAt(json, 0, 0).containsKey('pageId'), isFalse);
      expect(_blockAt(json, 0, 0).containsKey('alignment'), isFalse);
      expect(_blockAt(json, 0, 1).containsKey('alignment'), isFalse);
      expect(
        _list(_blockAt(json, 0, 1)['runs']),
        isEmpty,
      );
    });

    test('encodes provenance source types with stable schema names', () {
      final expectedBySource = <DocumentSourceType, Map<String, Object?>>{
        DocumentSourceType.created: <String, Object?>{'sourceType': 'created'},
        DocumentSourceType.imported: <String, Object?>{
          'sourceType': 'imported',
          'importedAt': '2026-12-24T10:29:30.000Z',
        },
        DocumentSourceType.scanned: <String, Object?>{
          'sourceType': 'scanned',
          'importedAt': '2026-12-24T10:29:30.000Z',
        },
        DocumentSourceType.derived: <String, Object?>{
          'sourceType': 'derived',
          'importedAt': '2026-12-24T10:29:30.000Z',
        },
      };

      for (final entry in expectedBySource.entries) {
        final document = _createdDocument().copyWith(
          provenance: DocumentProvenance(
            source: entry.key,
            importedAt:
                entry.key == DocumentSourceType.created ? null : _importedAt,
          ),
        );

        expect(
          _map(_codec.toJson(document)['provenance']),
          equals(entry.value),
          reason: entry.key.name,
        );
      }
    });
  });

  group('round-trip', () {
    test('decode(encode(document)) round-trips the sample document', () {
      expect(
        _codec.decode(_codec.encode(_sampleDocument())),
        _sampleDocument(),
      );
    });

    test('round-trips created documents with empty runs and whitespace text',
        () {
      final document = _createdDocument();

      expect(_codec.decode(_codec.encode(document)), document);
    });

    test('accepts explicit nulls for optional fields', () {
      final payload = _validPayload();
      _provenance(payload)['sourceFileName'] = null;
      _pageAt(payload, 1)['label'] = null;
      _sectionAt(payload, 1)['title'] = null;
      _blockAt(payload, 0, 1)['pageId'] = null;

      final expected = _sampleDocument().copyWith(
        provenance: DocumentProvenance(
          source: DocumentSourceType.imported,
          importedAt: _importedAt,
        ),
      );

      expect(_codec.decode(jsonEncode(payload)), expected);
    });

    test('treats explicit null paragraph alignment as start', () {
      final payload = _validPayload();
      _blockAt(payload, 0, 1)['alignment'] = null;

      final decoded = _codec.decode(jsonEncode(payload));

      final paragraph = decoded.sections.first.blocks[1] as ParagraphBlock;
      expect(paragraph.alignment, ParagraphAlignment.start);
      expect(paragraph.runs, <TextRun>[TextRun(text: 'Second paragraph')]);
    });

    test('reads version 1 payloads with paragraphs aligned to start', () {
      final payload = _validPayload()..['schemaVersion'] = 1;
      for (final section in _list(payload['sections'])) {
        for (final block in _list(_map(section)['blocks'])) {
          _map(block).remove('alignment');
        }
      }

      final decoded = _codec.decode(jsonEncode(payload));

      final first = decoded.sections.first.blocks[0] as ParagraphBlock;
      final second = decoded.sections.first.blocks[1] as ParagraphBlock;
      expect(first.alignment, ParagraphAlignment.start);
      expect(second.alignment, ParagraphAlignment.start);
      expect(second.runs, <TextRun>[TextRun(text: 'Second paragraph')]);
      expect(decoded.id, 'doc-1');
      expect(decoded.sections.first.title, 'Introduction');
    });

    test('rejects a paragraph alignment field in version 1 payloads', () {
      final payload = _validPayload()..['schemaVersion'] = 1;
      _blockAt(payload, 0, 1)['alignment'] = 'center';

      expect(
        () => _codec.decode(jsonEncode(payload)),
        throwsA(
          isA<InvalidDocumentException>().having(
            (error) => error.message,
            'message',
            contains('unknown field "alignment"'),
          ),
        ),
      );
    });

    test('accepts explicit null source fields for created documents', () {
      final document = _createdDocument();
      final payload =
          jsonDecode(_codec.encode(document)) as Map<String, Object?>;
      _provenance(payload)['sourceFileName'] = null;
      _provenance(payload)['importedAt'] = null;

      expect(_codec.decode(jsonEncode(payload)), document);
    });

    test('normalizes UTC-offset timestamps to UTC', () {
      final payload = _validPayload();
      _metadata(payload)['createdAt'] = '2026-12-24T12:30:00+02:00';

      final decoded = _codec.decode(jsonEncode(payload));

      expect(decoded.metadata.createdAt, _createdAt);
      expect(decoded.metadata.createdAt.isUtc, isTrue);
    });
  });

  group('schema and payload errors', () {
    test('rejects malformed JSON', () {
      for (final raw in <String>['', '{', 'not json']) {
        expect(
          () => _codec.decode(raw),
          throwsA(
            isA<InvalidDocumentException>().having(
              (error) => error.message,
              'message',
              contains('malformed JSON'),
            ),
          ),
          reason: raw,
        );
      }
    });

    test('rejects non-object top-level payloads', () {
      for (final payload in <Object?>[
        <Object?>[],
        'text',
        1,
        true,
        null,
      ]) {
        expect(
          () => _codec.decode(jsonEncode(payload)),
          throwsA(
            isA<InvalidDocumentException>().having(
              (error) => error.message,
              'message',
              contains('document must be a JSON object'),
            ),
          ),
          reason: '$payload',
        );
      }
    });

    test('rejects a missing or non-integer schema version', () {
      _expectInvalid(
        (payload) => payload.remove('schemaVersion'),
        messageContains: 'schemaVersion',
      );
      for (final value in <Object?>['1', 1.0, true, null]) {
        _expectInvalid(
          (payload) => payload['schemaVersion'] = value,
          messageContains: 'schemaVersion',
          reason: '$value',
        );
      }
    });

    test('rejects unsupported schema versions before checking fields', () {
      final payload = _validPayload();
      payload['schemaVersion'] = 3;
      payload['futureField'] = true;

      expect(
        () => _codec.decode(jsonEncode(payload)),
        throwsA(
          isA<UnsupportedDocumentSchemaException>()
              .having((error) => error.foundVersion, 'foundVersion', 3)
              .having(
                (error) => error.supportedVersion,
                'supportedVersion',
                2,
              )
              .having(
                (error) => error.toString(),
                'toString',
                startsWith('DocumentException: '),
              ),
        ),
      );
    });

    test('rejects unknown fields at every object level', () {
      final mutators = <String, void Function(Map<String, Object?>)>{
        'document': (payload) => payload['extra'] = true,
        'metadata': (payload) => _metadata(payload)['extra'] = true,
        'provenance': (payload) => _provenance(payload)['extra'] = true,
        'page': (payload) => _pageAt(payload, 0)['extra'] = true,
        'section': (payload) => _sectionAt(payload, 0)['extra'] = true,
        'paragraph': (payload) => _blockAt(payload, 0, 0)['extra'] = true,
        'run': (payload) => _runAt(payload, 0, 0, 0)['extra'] = true,
      };

      for (final entry in mutators.entries) {
        _expectInvalid(
          entry.value,
          messageContains: 'unknown field "extra"',
          reason: entry.key,
        );
      }
    });
  });

  group('metadata validation', () {
    test('rejects missing required fields', () {
      for (final key in <String>[
        'title',
        'authors',
        'createdAt',
        'updatedAt',
      ]) {
        _expectInvalid(
          (payload) => _metadata(payload).remove(key),
          messageContains: 'missing required field "$key"',
          reason: key,
        );
      }
    });

    test('rejects wrong field types', () {
      _expectInvalid(
        (payload) => payload['metadata'] = <Object?>[],
        messageContains: 'metadata must be a JSON object',
      );
      _expectInvalid(
        (payload) => _metadata(payload)['title'] = 1,
        messageContains: 'metadata.title must be a string',
      );
      _expectInvalid(
        (payload) => _metadata(payload)['authors'] = 'Ada',
        messageContains: 'metadata.authors must be a JSON array',
      );
      _expectInvalid(
        (payload) => _metadata(payload)['authors'] = <Object?>[1],
        messageContains: 'metadata.authors[0] must be a string',
      );
      _expectInvalid(
        (payload) => _metadata(payload)['createdAt'] = 1,
        messageContains: 'metadata.createdAt must be a string',
      );
      _expectInvalid(
        (payload) => _metadata(payload)['updatedAt'] = null,
        messageContains: 'metadata.updatedAt must be a string',
      );
    });

    test('propagates metadata domain validation as typed errors', () {
      _expectInvalid(
        (payload) => _metadata(payload)['title'] = '   ',
        messageContains: 'title must not be empty',
      );
      _expectInvalid(
        (payload) => _metadata(payload)['authors'] = <Object?>['  '],
        messageContains: 'author must not be empty',
      );
      _expectInvalid(
        (payload) =>
            _metadata(payload)['updatedAt'] = '2026-12-24T09:00:00.000Z',
        messageContains: 'updatedAt must not be before createdAt',
      );
    });

    test('rejects invalid or zone-less timestamps', () {
      for (final value in <String>[
        'not-a-date',
        '2026-12-24T10:30:00',
        '2026-12-24',
      ]) {
        _expectInvalid(
          (payload) => _metadata(payload)['createdAt'] = value,
          messageContains: 'ISO-8601 UTC timestamp',
          reason: value,
        );
      }
    });
  });

  group('provenance validation', () {
    test('rejects malformed provenance shape and sourceType', () {
      _expectInvalid(
        (payload) => payload['provenance'] = <Object?>[],
        messageContains: 'provenance must be a JSON object',
      );
      _expectInvalid(
        (payload) => _provenance(payload).remove('sourceType'),
        messageContains: 'missing required field "sourceType"',
      );
      _expectInvalid(
        (payload) => _provenance(payload)['sourceType'] = 1,
        messageContains: 'provenance.sourceType must be a string',
      );
      _expectInvalid(
        (payload) => _provenance(payload)['sourceType'] = 'downloaded',
        messageContains: 'unsupported value: downloaded',
      );
    });

    test('rejects source metadata on created documents', () {
      _expectInvalid(
        (payload) => _provenance(payload)['sourceType'] = 'created',
        messageContains: 'created documents must not',
      );
      _expectInvalid(
        (payload) {
          final provenance = _provenance(payload);
          provenance['sourceType'] = 'created';
          provenance.remove('sourceFileName');
        },
        messageContains: 'created documents must not',
      );
    });

    test('requires importedAt for non-created sources', () {
      for (final source in <String>['imported', 'scanned', 'derived']) {
        _expectInvalid(
          (payload) {
            final provenance = _provenance(payload);
            provenance['sourceType'] = source;
            provenance.remove('importedAt');
          },
          messageContains: 'require importedAt',
          reason: source,
        );
        _expectInvalid(
          (payload) {
            final provenance = _provenance(payload);
            provenance['sourceType'] = source;
            provenance['importedAt'] = null;
          },
          messageContains: 'require importedAt',
          reason: '$source with null',
        );
      }
    });

    test('rejects wrong optional field types and invalid importedAt', () {
      _expectInvalid(
        (payload) => _provenance(payload)['sourceFileName'] = 1,
        messageContains: 'provenance.sourceFileName must be a string or null',
      );
      _expectInvalid(
        (payload) => _provenance(payload)['importedAt'] = 1,
        messageContains: 'provenance.importedAt must be a string',
      );
      for (final value in <String>[
        'bad',
        '2026-12-24T10:29:30',
        '2026-12-24',
      ]) {
        _expectInvalid(
          (payload) => _provenance(payload)['importedAt'] = value,
          messageContains: 'ISO-8601 UTC timestamp',
          reason: value,
        );
      }
      _expectInvalid(
        (payload) => _provenance(payload)['sourceFileName'] = 'dir/file.pdf',
        messageContains: 'plain file name',
      );
    });
  });

  group('pages, sections, and blocks validation', () {
    test('rejects malformed page entries', () {
      _expectInvalid(
        (payload) => payload['pages'] = <String, Object?>{},
        messageContains: 'document.pages must be a JSON array',
      );
      _expectInvalid(
        (payload) => _list(payload['pages'])[0] = 'page',
        messageContains: 'document.pages[0] must be a JSON object',
      );
      _expectInvalid(
        (payload) => _pageAt(payload, 0).remove('id'),
        messageContains: 'missing required field "id"',
      );
      _expectInvalid(
        (payload) => _pageAt(payload, 0)['id'] = 1,
        messageContains: 'document.pages[0].id must be a string',
      );
      _expectInvalid(
        (payload) => _pageAt(payload, 0)['label'] = 1,
        messageContains: 'document.pages[0].label must be a string or null',
      );
      _expectInvalid(
        (payload) => _pageAt(payload, 0)['label'] = '  ',
        messageContains: 'label must not be empty',
      );
    });

    test('rejects malformed section entries', () {
      _expectInvalid(
        (payload) => payload['sections'] = <String, Object?>{},
        messageContains: 'document.sections must be a JSON array',
      );
      _expectInvalid(
        (payload) => _list(payload['sections'])[0] = 'section',
        messageContains: 'document.sections[0] must be a JSON object',
      );
      _expectInvalid(
        (payload) => _sectionAt(payload, 0).remove('id'),
        messageContains: 'missing required field "id"',
      );
      _expectInvalid(
        (payload) => _sectionAt(payload, 0)['title'] = 1,
        messageContains: 'document.sections[0].title must be a string or null',
      );
      _expectInvalid(
        (payload) => _sectionAt(payload, 0).remove('blocks'),
        messageContains: 'missing required field "blocks"',
      );
      _expectInvalid(
        (payload) => _sectionAt(payload, 0)['blocks'] = <String, Object?>{},
        messageContains: 'document.sections[0].blocks must be a JSON array',
      );
    });

    test('rejects malformed blocks and runs', () {
      _expectInvalid(
        (payload) => _list(_sectionAt(payload, 0)['blocks'])[0] = 'block',
        messageContains: 'document.sections[0].blocks[0] must be a JSON object',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 0).remove('type'),
        messageContains: 'missing required field "type"',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 0)['type'] = 1,
        messageContains: 'document.sections[0].blocks[0].type must be a string',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 0)['type'] = 'table',
        messageContains: 'unsupported value: table',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 0).remove('id'),
        messageContains: 'missing required field "id"',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 0)['runs'] = <String, Object?>{},
        messageContains:
            'document.sections[0].blocks[0].runs must be a JSON array',
      );
      _expectInvalid(
        (payload) => _list(_blockAt(payload, 0, 0)['runs'])[0] = 'run',
        messageContains:
            'document.sections[0].blocks[0].runs[0] must be a JSON object',
      );
      _expectInvalid(
        (payload) => _runAt(payload, 0, 0, 0).remove('text'),
        messageContains: 'missing required field "text"',
      );
      _expectInvalid(
        (payload) => _runAt(payload, 0, 0, 0)['text'] = 1,
        messageContains:
            'document.sections[0].blocks[0].runs[0].text must be a string',
      );
      _expectInvalid(
        (payload) => _runAt(payload, 0, 0, 0)['text'] = '',
        messageContains: 'text must not be empty',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 0)['pageId'] = 1,
        messageContains:
            'document.sections[0].blocks[0].pageId must be a string or null',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 0)['pageId'] = ' ',
        messageContains: 'pageId must not be empty',
      );
    });

    test('validates paragraph alignment values and types', () {
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 1)['alignment'] = 1,
        messageContains:
            'document.sections[0].blocks[1].alignment must be a string or null',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 1)['alignment'] = 'middle',
        messageContains: 'alignment has unsupported value: middle',
      );

      for (final alignment in ParagraphAlignment.values) {
        final payload = _validPayload();
        _blockAt(payload, 0, 1)['alignment'] = alignment.name;
        final decoded = _codec.decode(jsonEncode(payload));
        final paragraph = decoded.sections.first.blocks[1] as ParagraphBlock;
        expect(paragraph.alignment, alignment, reason: alignment.name);
      }
    });

    test('propagates document invariant violations as typed errors', () {
      _expectInvalid(
        (payload) => payload['id'] = '  ',
        messageContains: 'id must not be empty',
      );
      _expectInvalid(
        (payload) => payload['sections'] = <Object?>[],
        messageContains: 'document must contain at least one section',
      );
      _expectInvalid(
        (payload) => _pageAt(payload, 1)['id'] = 'page-1',
        messageContains: 'duplicate page id: page-1',
      );
      _expectInvalid(
        (payload) => _sectionAt(payload, 1)['id'] = 'sec-1',
        messageContains: 'duplicate section id: sec-1',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 1)['id'] = 'p-1',
        messageContains: 'duplicate block id: p-1',
      );
      _expectInvalid(
        (payload) => _blockAt(payload, 0, 0)['pageId'] = 'page-unknown',
        messageContains: 'references unknown page page-unknown',
      );
    });
  });
}
