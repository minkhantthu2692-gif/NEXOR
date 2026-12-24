import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/errors/storage_exceptions.dart';
import 'package:universal_document_studio/core/storage/storage.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/features/documents/data/document_json_codec.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_repository.dart';
import 'package:universal_document_studio/features/documents/domain/document.dart';
import 'package:universal_document_studio/features/documents/domain/document_block.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_metadata.dart';
import 'package:universal_document_studio/features/documents/domain/document_page.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';
import 'package:universal_document_studio/features/documents/domain/document_section.dart';
import 'package:universal_document_studio/features/documents/domain/text_run.dart';
import 'package:universal_document_studio/platform/storage/file_system_file_store.dart';

const _codec = DocumentJsonCodec();
final _createdAt = DateTime.utc(2026, 12, 24, 10, 30);
final _updatedAt = DateTime.utc(2026, 12, 24, 11, 45);
final _importedAt = DateTime.utc(2026, 12, 24, 10, 29, 30);
final _documentsPath = StoragePath.parse('documents');

Document _document(
  String id, {
  String title = 'Field Notes',
  String body = 'Hello world',
  DateTime? updatedAt,
}) {
  return Document(
    id: id,
    metadata: DocumentMetadata(
      title: title,
      authors: const <String>['Ada Lovelace'],
      createdAt: _createdAt,
      updatedAt: updatedAt ?? _createdAt,
    ),
    provenance: DocumentProvenance(
      source: DocumentSourceType.imported,
      sourceFileName: 'field-notes.pdf',
      importedAt: _importedAt,
    ),
    pages: <DocumentPage>[
      DocumentPage(id: 'page-1', label: 'Cover'),
    ],
    sections: <DocumentSection>[
      DocumentSection(
        id: 'sec-1',
        title: 'Introduction',
        blocks: <DocumentBlock>[
          ParagraphBlock(
            id: 'p-1',
            pageId: 'page-1',
            runs: <TextRun>[TextRun(text: body)],
          ),
        ],
      ),
    ],
  );
}

String _fileNameForId(String id) {
  final hex = utf8
      .encode(id)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return 'doc-$hex.json';
}

StoragePath _pathForId(String id) {
  return _documentsPath.child(_fileNameForId(id));
}

Map<String, Object?> _payloadFor(Document document) {
  return jsonDecode(_codec.encode(document)) as Map<String, Object?>;
}

Future<void> _writePayload(
  FileStore store,
  String id,
  Object payload,
) {
  final bytes = utf8.encode(payload is String ? payload : jsonEncode(payload));
  return store.writeBytes(_pathForId(id), bytes);
}

Matcher _storageFailure(
  String operation,
  String? documentId,
  String causeOperation,
) {
  return throwsA(
    isA<DocumentStorageException>()
        .having((error) => error.operation, 'operation', operation)
        .having((error) => error.documentId, 'documentId', documentId)
        .having(
          (error) => error.cause,
          'cause',
          isA<StorageIoException>().having(
            (error) => error.operation,
            'operation',
            causeOperation,
          ),
        ),
  );
}

void main() {
  group('FileStoreDocumentRepository CRUD', () {
    late InMemoryFileStore store;
    late FileStoreDocumentRepository repository;

    setUp(() {
      store = InMemoryFileStore();
      repository = FileStoreDocumentRepository(store);
    });

    test('create stores canonical JSON under a safe hex file name', () async {
      final document = _document('doc-1');

      await repository.create(document);

      expect(await repository.read('doc-1'), document);
      expect(await store.list(_documentsPath), [_fileNameForId('doc-1')]);
      expect(_fileNameForId('doc-1'), 'doc-646f632d31.json');
      expect(
        await store.readBytes(_pathForId('doc-1')),
        utf8.encode(_codec.encode(document)),
      );
    });

    test('create rejects duplicates without changing existing data', () async {
      final original = _document('doc-1');
      await repository.create(original);

      await expectLater(
        repository.create(_document('doc-1', title: 'Replacement')),
        throwsA(
          isA<DocumentAlreadyExistsException>().having(
            (error) => error.documentId,
            'documentId',
            'doc-1',
          ),
        ),
      );

      expect(await repository.read('doc-1'), original);
      expect(await store.list(_documentsPath), hasLength(1));
    });

    test('update replaces an existing document in place', () async {
      await repository.create(_document('doc-1'));
      final updated = _document(
        'doc-1',
        title: 'Revised Notes',
        body: 'Updated body',
        updatedAt: _updatedAt,
      );

      await repository.update(updated);

      expect(await repository.read('doc-1'), updated);
      expect(await repository.list(), [updated]);
      expect(
        await store.readBytes(_pathForId('doc-1')),
        utf8.encode(_codec.encode(updated)),
      );
    });

    test('update rejects missing documents without creating them', () async {
      await expectLater(
        repository.update(_document('missing')),
        throwsA(
          isA<DocumentNotFoundException>().having(
            (error) => error.documentId,
            'documentId',
            'missing',
          ),
        ),
      );

      expect(await repository.list(), isEmpty);
      expect(await store.list(_documentsPath), isEmpty);
    });

    test('delete removes one document and leaves others intact', () async {
      final remaining = _document('doc-2');
      await repository.create(_document('doc-1'));
      await repository.create(remaining);

      await repository.delete('doc-1');

      expect(await repository.list(), [remaining]);
      await expectLater(
        repository.read('doc-1'),
        throwsA(isA<DocumentNotFoundException>()),
      );
      await expectLater(
        repository.update(_document('doc-1')),
        throwsA(isA<DocumentNotFoundException>()),
      );
      await expectLater(
        repository.delete('doc-1'),
        throwsA(isA<DocumentNotFoundException>()),
      );
    });

    test('read rejects missing documents', () async {
      await expectLater(
        repository.read('missing'),
        throwsA(
          isA<DocumentNotFoundException>().having(
            (error) => error.documentId,
            'documentId',
            'missing',
          ),
        ),
      );
    });

    test('list returns documents sorted by id and ignores unrelated files',
        () async {
      final beta = _document('Beta');
      final alpha = _document('alpha');
      final zeta = _document('zeta');
      await repository.create(zeta);
      await repository.create(alpha);
      await repository.create(beta);

      final unrelated = <String, List<int>>{
        'documents/notes.json': utf8.encode('{}'),
        'documents/doc-zz.json': utf8.encode('{}'),
        'documents/doc-6.json': utf8.encode('{}'),
        'documents/doc-c3.json': <int>[0xff],
        'documents/doc-${'61' * 121}.json': utf8.encode('{}'),
        'documents/doc-61.txt': utf8.encode('{}'),
        'documents/doc-61.json.bak': utf8.encode('{}'),
        'documents/nested/doc-61.json': utf8.encode('{}'),
        'elsewhere/doc-61.json': utf8.encode('{}'),
      };
      for (final entry in unrelated.entries) {
        await store.writeBytes(StoragePath.parse(entry.key), entry.value);
      }

      final documents = await repository.list();

      expect(documents, [beta, alpha, zeta]);
      expect(() => documents.clear(), throwsUnsupportedError);
    });

    test('persists data across repository instances sharing a store', () async {
      final first = FileStoreDocumentRepository(store);
      final second = FileStoreDocumentRepository(store);
      final document = _document('doc-1');

      await first.create(document);

      expect(await second.read('doc-1'), document);
      final updated =
          _document('doc-1', body: 'Changed', updatedAt: _updatedAt);
      await second.update(updated);
      expect(await first.read('doc-1'), updated);
      expect(await first.list(), [updated]);
    });

    test('supports arbitrary ids without collisions or path traversal',
        () async {
      const ids = <String>[
        '..',
        '.',
        '/',
        '\\',
        'a/b',
        'a\\b',
        '../documents/evil',
        'with space',
        '  padded  ',
        'line\nbreak',
        '\u0000',
        '日本語',
        'A',
        'a',
        'doc-1',
      ];
      final expected = <String, Document>{
        for (final id in ids) id: _document(id, body: 'Body for $id'),
      };

      for (final document in expected.values) {
        await repository.create(document);
      }

      final listed = await repository.list();
      final sortedIds = ids.toList()..sort();
      expect(listed.map((document) => document.id).toList(), sortedIds);
      for (final id in ids) {
        expect(await repository.read(id), expected[id]);
        expect(
          await store.readBytes(_pathForId(id)),
          utf8.encode(_codec.encode(expected[id]!)),
        );
      }

      final names = await store.list(_documentsPath);
      expect(names, hasLength(ids.length));
      for (final name in names) {
        expect(name, matches(RegExp(r'^doc-[0-9a-f]+\.json$')));
        expect(name, isNot(contains('/')));
      }
      expect(await store.exists(StoragePath.parse('evil.json')), isFalse);
    });

    test('accepts a 120-byte UTF-8 id at the file name boundary', () async {
      final id = 'é' * 60;
      final document = _document(id);

      await repository.create(document);

      expect(utf8.encode(id), hasLength(120));
      expect(_fileNameForId(id), hasLength(249));
      expect(await repository.read(id), document);
      expect(await store.list(_documentsPath), [_fileNameForId(id)]);
    });

    test('rejects ids longer than 120 UTF-8 bytes on every operation',
        () async {
      final tooLong = 'a' * 121;

      await expectLater(
        repository.create(_document(tooLong)),
        throwsA(
          isA<InvalidDocumentIdException>()
              .having((error) => error.documentId, 'documentId', tooLong)
              .having((error) => error.reason, 'reason', contains('120')),
        ),
      );
      await expectLater(
        repository.read(tooLong),
        throwsA(isA<InvalidDocumentIdException>()),
      );
      await expectLater(
        repository.delete(tooLong),
        throwsA(isA<InvalidDocumentIdException>()),
      );
      expect(await store.list(_documentsPath), isEmpty);

      final multiByteTooLong = '${'é' * 60}a';
      await expectLater(
        repository.create(_document(multiByteTooLong)),
        throwsA(isA<InvalidDocumentIdException>()),
      );
    });

    test('rejects blank ids on read and delete', () async {
      for (final id in <String>['', '   ', '\t\n']) {
        await expectLater(
          repository.read(id),
          throwsA(
            isA<InvalidDocumentIdException>().having(
              (error) => error.documentId,
              'documentId',
              id,
            ),
          ),
        );
        await expectLater(
          repository.delete(id),
          throwsA(
            isA<InvalidDocumentIdException>().having(
              (error) => error.documentId,
              'documentId',
              id,
            ),
          ),
        );
      }
      expect(await store.list(_documentsPath), isEmpty);
    });

    test('rejects ids that cannot round-trip through UTF-8', () async {
      const id = '\uD800';

      await expectLater(
        repository.create(_document(id)),
        throwsA(
          isA<InvalidDocumentIdException>().having(
            (error) => error.documentId,
            'documentId',
            id,
          ),
        ),
      );
      expect(await store.list(_documentsPath), isEmpty);
    });
  });

  group('FileStoreDocumentRepository payload errors', () {
    late InMemoryFileStore store;
    late FileStoreDocumentRepository repository;

    setUp(() {
      store = InMemoryFileStore();
      repository = FileStoreDocumentRepository(store);
    });

    test('wraps malformed JSON with read context', () async {
      await _writePayload(store, 'doc-1', '{not json');

      await expectLater(
        repository.read('doc-1'),
        throwsA(
          isA<DocumentStorageException>()
              .having((error) => error.operation, 'operation', 'read')
              .having((error) => error.documentId, 'documentId', 'doc-1')
              .having(
                (error) => error.cause,
                'cause',
                isA<InvalidDocumentException>(),
              )
              .having(
                (error) => error.message,
                'message',
                contains('"doc-1"'),
              ),
        ),
      );
    });

    test('wraps malformed UTF-8 bytes with read context', () async {
      await store.writeBytes(_pathForId('doc-1'), <int>[0xc3, 0x28]);

      await expectLater(
        repository.read('doc-1'),
        throwsA(
          isA<DocumentStorageException>()
              .having((error) => error.operation, 'operation', 'read')
              .having((error) => error.documentId, 'documentId', 'doc-1')
              .having(
                (error) => error.cause,
                'cause',
                isA<FormatException>(),
              ),
        ),
      );
    });

    test('wraps invalid document payloads with read context', () async {
      await _writePayload(store, 'doc-1', <String, Object?>{
        'schemaVersion': 1,
      });

      await expectLater(
        repository.read('doc-1'),
        throwsA(
          isA<DocumentStorageException>()
              .having((error) => error.operation, 'operation', 'read')
              .having((error) => error.documentId, 'documentId', 'doc-1')
              .having(
                (error) => error.cause,
                'cause',
                isA<InvalidDocumentException>(),
              ),
        ),
      );
    });

    test('wraps payloads stored under the wrong file id', () async {
      await _writePayload(store, 'doc-1', _payloadFor(_document('other')));

      await expectLater(
        repository.read('doc-1'),
        throwsA(
          isA<DocumentStorageException>()
              .having((error) => error.operation, 'operation', 'read')
              .having((error) => error.documentId, 'documentId', 'doc-1')
              .having(
                (error) => error.cause,
                'cause',
                isA<InvalidDocumentException>().having(
                  (error) => error.reason,
                  'reason',
                  contains('does not match'),
                ),
              ),
        ),
      );
    });

    test('propagates unsupported schema versions instead of wrapping',
        () async {
      await _writePayload(store, 'doc-1', <String, Object?>{
        ..._payloadFor(_document('doc-1')),
        'schemaVersion': 2,
      });

      final readMatcher = throwsA(
        isA<UnsupportedDocumentSchemaException>()
            .having((error) => error.foundVersion, 'foundVersion', 2)
            .having((error) => error.supportedVersion, 'supportedVersion', 1),
      );
      await expectLater(repository.read('doc-1'), readMatcher);
      await expectLater(repository.list(), readMatcher);
    });

    test('list fails on corrupt matched documents instead of skipping them',
        () async {
      await repository.create(_document('alpha'));
      await _writePayload(store, 'b', '{broken');

      await expectLater(
        repository.list(),
        throwsA(
          isA<DocumentStorageException>()
              .having((error) => error.operation, 'operation', 'list')
              .having((error) => error.documentId, 'documentId', 'b')
              .having(
                (error) => error.cause,
                'cause',
                isA<InvalidDocumentException>(),
              ),
        ),
      );
    });

    test('list rejects payloads stored under the wrong file id', () async {
      await _writePayload(store, 'doc-1', _payloadFor(_document('other')));

      await expectLater(
        repository.list(),
        throwsA(
          isA<DocumentStorageException>()
              .having((error) => error.operation, 'operation', 'list')
              .having((error) => error.documentId, 'documentId', 'doc-1')
              .having(
                (error) => error.cause,
                'cause',
                isA<InvalidDocumentException>(),
              ),
        ),
      );
    });
  });

  group('FileStoreDocumentRepository storage failures', () {
    test('wraps create failures from exists and write', () async {
      final existsFailure = FileStoreDocumentRepository(
        _FailingFileStore(failExists: true),
      );
      await expectLater(
        existsFailure.create(_document('doc-1')),
        _storageFailure('create', 'doc-1', 'exists'),
      );

      final writeFailure = FileStoreDocumentRepository(
        _FailingFileStore(failWrite: true),
      );
      await expectLater(
        writeFailure.create(_document('doc-1')),
        _storageFailure('create', 'doc-1', 'write'),
      );
    });

    test('wraps update failures from exists and write', () async {
      final existsFailure = FileStoreDocumentRepository(
        _FailingFileStore(failExists: true),
      );
      await expectLater(
        existsFailure.update(_document('doc-1')),
        _storageFailure('update', 'doc-1', 'exists'),
      );

      final writeFailure = FileStoreDocumentRepository(
        _FailingFileStore(existsValue: true, failWrite: true),
      );
      await expectLater(
        writeFailure.update(_document('doc-1')),
        _storageFailure('update', 'doc-1', 'write'),
      );
    });

    test('wraps read failures', () async {
      final repository = FileStoreDocumentRepository(
        _FailingFileStore(failRead: true),
      );

      await expectLater(
        repository.read('doc-1'),
        _storageFailure('read', 'doc-1', 'read'),
      );
    });

    test('wraps delete failures', () async {
      final repository = FileStoreDocumentRepository(
        _FailingFileStore(failDelete: true),
      );

      await expectLater(
        repository.delete('doc-1'),
        _storageFailure('delete', 'doc-1', 'delete'),
      );
    });

    test('wraps list failures', () async {
      final repository = FileStoreDocumentRepository(
        _FailingFileStore(failList: true),
      );

      await expectLater(
        repository.list(),
        _storageFailure('list', null, 'list'),
      );
    });

    test('wraps list read failures with list context', () async {
      final repository = FileStoreDocumentRepository(
        _FailingFileStore(
          listValue: <String>['doc-61.json'],
          failRead: true,
        ),
      );

      await expectLater(
        repository.list(),
        _storageFailure('list', 'a', 'read'),
      );
    });

    test('wraps a missing file during list instead of reporting not found',
        () async {
      final repository = FileStoreDocumentRepository(
        _FailingFileStore(
          listValue: <String>['doc-61.json'],
          readError: const StorageNotFoundException('documents/doc-61.json'),
        ),
      );

      await expectLater(
        repository.list(),
        throwsA(
          isA<DocumentStorageException>()
              .having((error) => error.operation, 'operation', 'list')
              .having((error) => error.documentId, 'documentId', 'a')
              .having(
                (error) => error.cause,
                'cause',
                isA<StorageNotFoundException>(),
              ),
        ),
      );
    });
  });

  group('FileStoreDocumentRepository FileSystemFileStore integration', () {
    late Directory sandbox;
    late Directory root;

    setUp(() async {
      sandbox = await Directory.systemTemp.createTemp(
        'nexor_document_repository_test_',
      );
      root = Directory('${sandbox.path}${Platform.pathSeparator}app-support');
    });

    tearDown(() async {
      if (await sandbox.exists()) {
        await sandbox.delete(recursive: true);
      }
    });

    FileSystemFileStore createStore() {
      return FileSystemFileStore(rootDirectoryResolver: () async => root);
    }

    test('persists documents across repository and adapter instances',
        () async {
      final repository = FileStoreDocumentRepository(createStore());
      final first = _document('doc-1');
      const arbitraryId = 'folder/../日本語 note';
      final second = _document(arbitraryId, body: 'Second body');
      await repository.create(first);
      await repository.create(second);
      final updated = _document(
        'doc-1',
        title: 'Revised Notes',
        body: 'Updated body',
        updatedAt: _updatedAt,
      );
      await repository.update(updated);

      final reopened = FileStoreDocumentRepository(createStore());

      expect(await reopened.read('doc-1'), updated);
      expect(await reopened.read(arbitraryId), second);
      expect(await reopened.list(), [updated, second]);

      final documentsDirectory = Directory(
        '${root.path}${Platform.pathSeparator}documents',
      );
      expect(await documentsDirectory.exists(), isTrue);
      final names = await documentsDirectory
          .list()
          .map(
            (entity) => entity.path.split(Platform.pathSeparator).last,
          )
          .toList();
      names.sort();
      final expectedNames = <String>[
        _fileNameForId('doc-1'),
        _fileNameForId(arbitraryId),
      ]..sort();
      expect(names, expectedNames);

      await reopened.delete('doc-1');
      expect(await reopened.list(), [second]);
      await expectLater(
        reopened.read('doc-1'),
        throwsA(isA<DocumentNotFoundException>()),
      );
    });

    test('lists empty when the documents directory does not exist', () async {
      final repository = FileStoreDocumentRepository(createStore());

      expect(await repository.list(), isEmpty);
      expect(await root.exists(), isFalse);
    });
  });
}

final class _FailingFileStore implements FileStore {
  _FailingFileStore({
    this.failExists = false,
    this.failRead = false,
    this.failWrite = false,
    this.failDelete = false,
    this.failList = false,
    this.existsValue = false,
    this.listValue = const <String>[],
    this.readError,
  });

  final bool failExists;
  final bool failRead;
  final bool failWrite;
  final bool failDelete;
  final bool failList;
  final bool existsValue;
  final List<String> listValue;
  final StorageException? readError;

  @override
  Future<bool> exists(StoragePath path) async {
    if (failExists) {
      throw StorageIoException('exists', path: path.value);
    }
    return existsValue;
  }

  @override
  Stream<List<int>> read(StoragePath path) {
    if (readError != null) {
      return Stream<List<int>>.error(readError!);
    }
    if (failRead) {
      return Stream<List<int>>.error(
        StorageIoException('read', path: path.value),
      );
    }
    return const Stream<List<int>>.empty();
  }

  @override
  Future<void> write(StoragePath path, Stream<List<int>> bytes) async {
    if (failWrite) {
      throw StorageIoException('write', path: path.value);
    }
  }

  @override
  Future<void> delete(StoragePath path) async {
    if (failDelete) {
      throw StorageIoException('delete', path: path.value);
    }
  }

  @override
  Future<List<String>> list(StoragePath directory) async {
    if (failList) {
      throw StorageIoException('list', path: directory.value);
    }
    return listValue;
  }
}
