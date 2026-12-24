import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/errors/storage_exceptions.dart';
import 'package:universal_document_studio/core/storage/storage.dart';
import 'package:universal_document_studio/platform/storage/file_system_file_store.dart';

void main() {
  group('FileSystemFileStore', () {
    late Directory sandbox;
    late Directory root;

    setUp(() async {
      sandbox = await Directory.systemTemp.createTemp('nexor_file_store_test_');
      root = Directory('${sandbox.path}${Platform.pathSeparator}app-support');
    });

    tearDown(() async {
      if (await sandbox.exists()) {
        await sandbox.delete(recursive: true);
      }
    });

    FileSystemFileStore createStore({RootDirectoryResolver? resolver}) {
      return FileSystemFileStore(
        rootDirectoryResolver: resolver ?? () async => root,
      );
    }

    Directory stagingDirectory() {
      return Directory(
        '${root.path}${Platform.pathSeparator}.nexor-tmp',
      );
    }

    test('persists bytes across adapter instances and replaces existing files',
        () async {
      final store = createStore();
      final path = StoragePath.parse('originals/report.txt');

      expect(await store.exists(path), isFalse);
      await store.writeBytes(path, [1, 2, 3]);
      expect(await store.exists(path), isTrue);

      final reopened = createStore();
      expect(await reopened.readBytes(path), [1, 2, 3]);

      await reopened.write(
        path,
        Stream<List<int>>.fromIterable([
          [4, 5],
          [6],
        ]),
      );
      expect(await reopened.readBytes(path), [4, 5, 6]);
      expect(await stagingDirectory().list().toList(), isEmpty);
      expect(
        (await Directory('${root.path}${Platform.pathSeparator}originals')
                .list()
                .toList())
            .map((entity) => entity.path.split(Platform.pathSeparator).last),
        ['report.txt'],
      );
    });

    test('creates a missing root and nested parent directories on write',
        () async {
      expect(await root.exists(), isFalse);
      final store = createStore();

      expect(await store.exists(StoragePath.parse('deep/doc.bin')), isFalse);
      expect(await root.exists(), isFalse);

      await store.writeBytes(StoragePath.parse('deep/nested/doc.bin'), [7, 8]);
      await store.writeBytes(StoragePath.parse('root.txt'), [9]);

      expect(await root.exists(), isTrue);
      expect(
        await store.readBytes(StoragePath.parse('deep/nested/doc.bin')),
        [7, 8],
      );
      expect(await store.readBytes(StoragePath.parse('root.txt')), [9]);
    });

    test('round-trips empty, binary, chunked, and unicode content', () async {
      final store = createStore();
      final emptyPath = StoragePath.parse('working/empty.bin');
      await store.write(emptyPath, const Stream<List<int>>.empty());
      expect(await store.exists(emptyPath), isTrue);
      expect(await store.readBytes(emptyPath), isEmpty);

      final payload = List<int>.generate(64 * 1024, (index) => index % 256);
      final binaryPath = StoragePath.parse('working/large.bin');
      await store.write(
        binaryPath,
        Stream<List<int>>.fromIterable([
          for (var offset = 0; offset < payload.length; offset += 1024)
            payload.sublist(offset, offset + 1024),
        ]),
      );

      final readBack = <int>[];
      await for (final chunk in store.read(binaryPath)) {
        readBack.addAll(chunk);
      }
      expect(readBack, payload);

      final unicodePath = StoragePath.parse('originals/日本語 レポート.txt');
      final unicodeBytes = utf8.encode('line 1\nline 2 日本語');
      await store.writeBytes(unicodePath, unicodeBytes);
      expect(await store.readBytes(unicodePath), unicodeBytes);
    });

    test('throws typed not-found errors for missing files', () async {
      final store = createStore();
      final missing = StoragePath.parse('originals/missing.pdf');

      expect(await store.exists(missing), isFalse);
      await expectLater(
        store.readBytes(missing),
        throwsA(
          isA<StorageNotFoundException>().having(
            (error) => error.path,
            'path',
            'originals/missing.pdf',
          ),
        ),
      );
      await expectLater(
        store.delete(missing),
        throwsA(
          isA<StorageNotFoundException>().having(
            (error) => error.path,
            'path',
            'originals/missing.pdf',
          ),
        ),
      );
      expect(await store.list(StoragePath.parse('missing')), isEmpty);
      expect(await root.exists(), isFalse);
    });

    test('deletes stored files strictly', () async {
      final store = createStore();
      final path = StoragePath.parse('working/doc.json');
      await store.writeBytes(path, [7]);

      await store.delete(path);
      expect(await store.exists(path), isFalse);

      await expectLater(
        store.delete(path),
        throwsA(isA<StorageNotFoundException>()),
      );
    });

    test('lists sorted immediate file names only', () async {
      final store = createStore();

      await store.writeBytes(StoragePath.parse('docs/b.txt'), [1]);
      await store.writeBytes(StoragePath.parse('docs/a.txt'), [1]);
      await store.writeBytes(StoragePath.parse('docs/nested/c.txt'), [1]);
      await store.writeBytes(StoragePath.parse('other/d.txt'), [1]);

      expect(await store.list(StoragePath.parse('docs')), ['a.txt', 'b.txt']);
      expect(await store.list(StoragePath.parse('missing')), isEmpty);
      expect(await store.list(StoragePath.parse('docs/a.txt')), isEmpty);
    });

    test('failed stream write keeps previous file intact and cleans up temp',
        () async {
      final store = createStore();
      final path = StoragePath.parse('working/doc.bin');
      await store.writeBytes(path, [9, 8, 7]);

      await expectLater(
        store.write(
          path,
          Stream<List<int>>.error(StateError('source failed')),
        ),
        throwsA(isA<StateError>()),
      );

      expect(await store.readBytes(path), [9, 8, 7]);
      expect(await stagingDirectory().list().toList(), isEmpty);

      Stream<List<int>> partiallyFailing() async* {
        yield [1, 2];
        throw StateError('source failed mid-stream');
      }

      await expectLater(
        store.write(path, partiallyFailing()),
        throwsA(isA<StateError>()),
      );
      expect(await store.readBytes(path), [9, 8, 7]);
      expect(await store.list(StoragePath.parse('working')), ['doc.bin']);
      expect(await stagingDirectory().list().toList(), isEmpty);
    });

    test('failed write to a new file leaves no partial file behind', () async {
      final store = createStore();
      final path = StoragePath.parse('working/new.bin');

      Stream<List<int>> partiallyFailing() async* {
        yield [1, 2, 3];
        throw StateError('source failed');
      }

      await expectLater(
        store.write(path, partiallyFailing()),
        throwsA(isA<StateError>()),
      );

      expect(await store.exists(path), isFalse);
      expect(await stagingDirectory().list().toList(), isEmpty);
    });

    test('treats directories as missing files and rejects writes over them',
        () async {
      final store = createStore();
      final child = StoragePath.parse('docs/a.txt');
      await store.writeBytes(child, [4]);

      await expectLater(
        store.readBytes(StoragePath.parse('docs')),
        throwsA(isA<StorageNotFoundException>()),
      );
      await expectLater(
        store.delete(StoragePath.parse('docs')),
        throwsA(isA<StorageNotFoundException>()),
      );

      await expectLater(
        store.writeBytes(StoragePath.parse('docs'), [5]),
        throwsA(
          isA<StorageIoException>()
              .having((error) => error.operation, 'operation', 'write')
              .having((error) => error.path, 'path', 'docs'),
        ),
      );

      expect(await store.readBytes(child), [4]);
      expect(await stagingDirectory().list().toList(), isEmpty);
    });

    test('wraps filesystem failures in StorageIoException', () async {
      final store = createStore();
      await store.writeBytes(StoragePath.parse('blocker'), [1]);

      await expectLater(
        store.writeBytes(StoragePath.parse('blocker/child.bin'), [2]),
        throwsA(
          isA<StorageIoException>()
              .having((error) => error.operation, 'operation', 'write')
              .having((error) => error.path, 'path', 'blocker/child.bin')
              .having(
                (error) => error.cause,
                'cause',
                isA<FileSystemException>(),
              ),
        ),
      );
      expect(await store.readBytes(StoragePath.parse('blocker')), [1]);
    });

    test('wraps root resolution failures and retries after they recover',
        () async {
      var attempts = 0;
      final store = createStore(
        resolver: () async {
          attempts++;
          if (attempts == 1) {
            throw const FileSystemException('root unavailable');
          }
          return root;
        },
      );

      await expectLater(
        store.exists(StoragePath.parse('a.txt')),
        throwsA(
          isA<StorageIoException>()
              .having((error) => error.operation, 'operation', 'resolve root')
              .having((error) => error.path, 'path', isNull)
              .having(
                (error) => error.cause,
                'cause',
                isA<FileSystemException>(),
              ),
        ),
      );
      expect(attempts, 1);

      await store.writeBytes(StoragePath.parse('a.txt'), [1]);
      expect(await store.readBytes(StoragePath.parse('a.txt')), [1]);
      expect(attempts, 2);
    });

    test('resolves the root lazily once for later operations', () async {
      var calls = 0;
      final store = createStore(
        resolver: () async {
          calls++;
          return root;
        },
      );

      expect(calls, 0);
      expect(await store.exists(StoragePath.parse('a.txt')), isFalse);
      expect(calls, 1);

      await store.writeBytes(StoragePath.parse('a.txt'), [1]);
      await store.readBytes(StoragePath.parse('a.txt'));
      await store.list(StoragePath.parse('missing'));
      await store.delete(StoragePath.parse('a.txt'));

      expect(calls, 1);
    });
  });
}
