import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/errors/storage_exceptions.dart';
import 'package:universal_document_studio/core/storage/storage.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_highlight_repository.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_highlight.dart';

final _highlightsPath = StoragePath.parse('document_highlights');

DocumentHighlight _highlight(String paragraphId) {
  return DocumentHighlight(paragraphId: paragraphId);
}

StoragePath _pathForId(String id) {
  final hex = utf8
      .encode(id)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return _highlightsPath.child('highlights-$hex.json');
}

Matcher _storageFailure(String operation, String? documentId) {
  return throwsA(
    isA<DocumentStorageException>()
        .having((error) => error.operation, 'operation', operation)
        .having((error) => error.documentId, 'documentId', documentId)
        .having((error) => error.cause, 'cause', isA<StorageIoException>()),
  );
}

final class _FailingFileStore implements FileStore {
  final InMemoryFileStore _inner = InMemoryFileStore();
  String? failingOperation;

  @override
  Future<bool> exists(StoragePath path) async {
    if (failingOperation == 'exists') {
      throw StorageIoException('exists', path: path.value);
    }
    return _inner.exists(path);
  }

  @override
  Future<List<String>> list(StoragePath directory) => _inner.list(directory);

  @override
  Stream<List<int>> read(StoragePath path) async* {
    if (failingOperation == 'read') {
      throw StorageIoException('read', path: path.value);
    }
    yield* _inner.read(path);
  }

  @override
  Future<void> write(StoragePath path, Stream<List<int>> bytes) async {
    if (failingOperation == 'write') {
      throw StorageIoException('write', path: path.value);
    }
    await _inner.write(path, bytes);
  }

  @override
  Future<void> delete(StoragePath path) async {
    if (failingOperation == 'delete') {
      throw StorageIoException('delete', path: path.value);
    }
    await _inner.delete(path);
  }
}

void main() {
  group('FileStoreDocumentHighlightRepository', () {
    late InMemoryFileStore store;
    late FileStoreDocumentHighlightRepository repository;

    setUp(() {
      store = InMemoryFileStore();
      repository = FileStoreDocumentHighlightRepository(store);
    });

    test('writes highlights as versioned JSON under a hex file name', () async {
      await repository.write('doc-1', <DocumentHighlight>[
        _highlight('block-1'),
      ]);

      final path = _pathForId('doc-1');
      expect(await store.exists(path), isTrue);
      final payload = jsonDecode(
        utf8.decode(await store.readBytes(path)),
      ) as Map<String, Object?>;
      expect(payload['schemaVersion'], 2);
      expect(payload['documentId'], 'doc-1');
      expect(payload['highlights'], hasLength(1));
      expect(await store.exists(StoragePath.parse('documents')), isFalse);
      expect(await store.exists(StoragePath.parse('document_notes')), isFalse);
    });

    test('read returns an empty list when no highlights were saved', () async {
      expect(await repository.read('doc-1'), isEmpty);
    });

    test('write replaces saved highlights and read returns them in order',
        () async {
      final first = _highlight('block-1');
      final second = _highlight('block-2');

      await repository.write('doc-1', <DocumentHighlight>[first, second]);
      expect(
        await repository.read('doc-1'),
        <DocumentHighlight>[first, second],
      );

      await repository.write('doc-1', <DocumentHighlight>[second]);
      expect(await repository.read('doc-1'), <DocumentHighlight>[second]);
    });

    test('round-trips whole and text-range highlights for one paragraph',
        () async {
      final highlights = <DocumentHighlight>[
        _highlight('block-1'),
        DocumentHighlight(paragraphId: 'block-1', start: 1, end: 4),
      ];

      await repository.write('doc-1', highlights);

      expect(await repository.read('doc-1'), highlights);
    });

    test('keeps highlights of different documents separate', () async {
      final first = _highlight('block-1');
      final second = _highlight('block-9');

      await repository.write('doc-1', <DocumentHighlight>[first]);
      await repository.write('doc-2', <DocumentHighlight>[second]);

      expect(await repository.read('doc-1'), <DocumentHighlight>[first]);
      expect(await repository.read('doc-2'), <DocumentHighlight>[second]);
    });

    test('delete removes saved highlights and is a no-op when none exist',
        () async {
      await repository.write('doc-1', <DocumentHighlight>[
        _highlight('block-1'),
      ]);

      await repository.delete('doc-1');
      expect(await store.exists(_pathForId('doc-1')), isFalse);
      expect(await repository.read('doc-1'), isEmpty);

      await repository.delete('doc-1');
      await repository.delete('doc-missing');
    });

    test('rejects blank and overlong document IDs', () async {
      await expectLater(
        repository.read('   '),
        throwsA(isA<InvalidDocumentIdException>()),
      );
      await expectLater(
        repository.write('a' * 121, <DocumentHighlight>[
          _highlight('block-1'),
        ]),
        throwsA(isA<InvalidDocumentIdException>()),
      );
      await expectLater(
        repository.delete('a' * 121),
        throwsA(isA<InvalidDocumentIdException>()),
      );
    });

    test('wraps malformed or mismatched stored highlight files', () async {
      await store.writeBytes(_pathForId('doc-1'), utf8.encode('{'));
      await expectLater(
        repository.read('doc-1'),
        throwsA(
          isA<DocumentStorageException>()
              .having(
                (error) => error.operation,
                'operation',
                'read highlights',
              )
              .having((error) => error.documentId, 'documentId', 'doc-1'),
        ),
      );

      final mismatched = jsonEncode(<String, Object?>{
        'schemaVersion': 2,
        'documentId': 'doc-2',
        'highlights': <Object?>[],
      });
      await store.writeBytes(_pathForId('doc-1'), utf8.encode(mismatched));
      await expectLater(
        repository.read('doc-1'),
        throwsA(isA<DocumentStorageException>()),
      );
    });

    test('rethrows an unsupported highlights schema version', () async {
      final unsupported = jsonEncode(<String, Object?>{
        'schemaVersion': 3,
        'documentId': 'doc-1',
        'highlights': <Object?>[],
      });
      await store.writeBytes(_pathForId('doc-1'), utf8.encode(unsupported));

      await expectLater(
        repository.read('doc-1'),
        throwsA(
          isA<UnsupportedDocumentSchemaException>().having(
            (error) => error.foundVersion,
            'foundVersion',
            3,
          ),
        ),
      );
    });

    test('wraps storage failures with typed document errors', () async {
      final failingStore = _FailingFileStore();
      final failing = FileStoreDocumentHighlightRepository(failingStore);

      failingStore.failingOperation = 'exists';
      await expectLater(
        failing.read('doc-1'),
        _storageFailure('read highlights', 'doc-1'),
      );
      await expectLater(
        failing.delete('doc-1'),
        _storageFailure('delete highlights', 'doc-1'),
      );

      failingStore.failingOperation = 'write';
      await expectLater(
        failing.write('doc-1', <DocumentHighlight>[_highlight('block-1')]),
        _storageFailure('save highlights', 'doc-1'),
      );
    });
  });
}
