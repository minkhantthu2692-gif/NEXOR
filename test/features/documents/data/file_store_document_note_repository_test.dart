import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/errors/storage_exceptions.dart';
import 'package:universal_document_studio/core/storage/storage.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_note_repository.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_note.dart';

final _createdAt = DateTime.utc(2026, 12, 26, 9);
final _updatedAt = DateTime.utc(2026, 12, 26, 10);
final _notesPath = StoragePath.parse('document_notes');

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

StoragePath _pathForId(String id) {
  final hex = utf8
      .encode(id)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return _notesPath.child('notes-$hex.json');
}

Matcher _storageFailure(
  String operation,
  String? documentId,
) {
  return throwsA(
    isA<DocumentStorageException>()
        .having((error) => error.operation, 'operation', operation)
        .having((error) => error.documentId, 'documentId', documentId)
        .having(
          (error) => error.cause,
          'cause',
          isA<StorageIoException>(),
        ),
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
  group('FileStoreDocumentNoteRepository', () {
    late InMemoryFileStore store;
    late FileStoreDocumentNoteRepository repository;

    setUp(() {
      store = InMemoryFileStore();
      repository = FileStoreDocumentNoteRepository(store);
    });

    test('writes notes as versioned JSON under a hex file name', () async {
      await repository.write('doc-1', <DocumentNote>[_note()]);

      final path = _pathForId('doc-1');
      expect(await store.exists(path), isTrue);
      final payload = jsonDecode(
        utf8.decode(await store.readBytes(path)),
      ) as Map<String, Object?>;
      expect(payload['schemaVersion'], 2);
      expect(payload['documentId'], 'doc-1');
      expect(payload['notes'], hasLength(1));
      expect(await store.exists(StoragePath.parse('documents')), isFalse);
    });

    test('read returns an empty list when no notes were saved', () async {
      expect(await repository.read('doc-1'), isEmpty);
    });

    test('write replaces saved notes and read returns them in order', () async {
      final first = _note();
      final second =
          _note(id: 'note-2', paragraphId: 'block-2', text: 'Second');

      await repository.write('doc-1', <DocumentNote>[first, second]);
      expect(await repository.read('doc-1'), <DocumentNote>[first, second]);

      final updated = first.copyWith(text: 'Revised', updatedAt: _updatedAt);
      await repository.write('doc-1', <DocumentNote>[updated]);
      expect(await repository.read('doc-1'), <DocumentNote>[updated]);
    });

    test('round-trips several notes for the same paragraph', () async {
      final first = _note();
      final second = _note(id: 'note-2', text: 'Second note');

      await repository.write('doc-1', <DocumentNote>[first, second]);

      expect(await repository.read('doc-1'), <DocumentNote>[first, second]);
    });

    test('keeps notes of different documents separate', () async {
      final first = _note();
      final second = _note(
        id: 'note-9',
        paragraphId: 'block-9',
        text: 'Other document',
      );

      await repository.write('doc-1', <DocumentNote>[first]);
      await repository.write('doc-2', <DocumentNote>[second]);

      expect(await repository.read('doc-1'), <DocumentNote>[first]);
      expect(await repository.read('doc-2'), <DocumentNote>[second]);
    });

    test('delete removes saved notes and is a no-op when none exist', () async {
      await repository.write('doc-1', <DocumentNote>[_note()]);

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
        repository.write('a' * 121, <DocumentNote>[_note()]),
        throwsA(isA<InvalidDocumentIdException>()),
      );
      await expectLater(
        repository.delete('a' * 121),
        throwsA(isA<InvalidDocumentIdException>()),
      );
    });

    test('wraps malformed or mismatched stored note files', () async {
      await store.writeBytes(_pathForId('doc-1'), utf8.encode('{'));
      await expectLater(
        repository.read('doc-1'),
        throwsA(
          isA<DocumentStorageException>()
              .having((error) => error.operation, 'operation', 'read notes')
              .having((error) => error.documentId, 'documentId', 'doc-1'),
        ),
      );

      final mismatched = jsonEncode(<String, Object?>{
        'schemaVersion': 2,
        'documentId': 'doc-2',
        'notes': <Object?>[],
      });
      await store.writeBytes(_pathForId('doc-1'), utf8.encode(mismatched));
      await expectLater(
        repository.read('doc-1'),
        throwsA(isA<DocumentStorageException>()),
      );
    });

    test('rethrows an unsupported notes schema version', () async {
      final unsupported = jsonEncode(<String, Object?>{
        'schemaVersion': 3,
        'documentId': 'doc-1',
        'notes': <Object?>[],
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
      final failing = FileStoreDocumentNoteRepository(failingStore);

      failingStore.failingOperation = 'exists';
      await expectLater(
        failing.read('doc-1'),
        _storageFailure('read notes', 'doc-1'),
      );
      await expectLater(
        failing.delete('doc-1'),
        _storageFailure('delete notes', 'doc-1'),
      );

      failingStore.failingOperation = 'write';
      await expectLater(
        failing.write('doc-1', <DocumentNote>[_note()]),
        _storageFailure('save notes', 'doc-1'),
      );
    });
  });
}
