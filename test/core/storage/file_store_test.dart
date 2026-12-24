import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/errors/storage_exceptions.dart';
import 'package:universal_document_studio/core/storage/storage.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';

void main() {
  group('InMemoryFileStore', () {
    late FileStore store;

    setUp(() {
      store = InMemoryFileStore();
    });

    test('writes and reads bytes, overwriting existing content', () async {
      final path = StoragePath.parse('originals/report.txt');

      await store.writeBytes(path, [1, 2, 3]);
      expect(await store.exists(path), isTrue);
      expect(await store.readBytes(path), [1, 2, 3]);

      await store.write(
        path,
        Stream<List<int>>.fromIterable([
          [4, 5],
          [6],
        ]),
      );
      expect(await store.readBytes(path), [4, 5, 6]);
    });

    test('throws when reading or deleting a missing file', () async {
      final missing = StoragePath.parse('originals/missing.pdf');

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
        throwsA(isA<StorageNotFoundException>()),
      );
    });

    test('deletes stored files', () async {
      final path = StoragePath.parse('working/doc.json');
      await store.writeBytes(path, [7]);

      await store.delete(path);

      expect(await store.exists(path), isFalse);
    });

    test('lists sorted immediate file names only', () async {
      await store.writeBytes(StoragePath.parse('docs/b.txt'), [1]);
      await store.writeBytes(StoragePath.parse('docs/a.txt'), [1]);
      await store.writeBytes(StoragePath.parse('docs/nested/c.txt'), [1]);
      await store.writeBytes(StoragePath.parse('other/d.txt'), [1]);

      expect(await store.list(StoragePath.parse('docs')), ['a.txt', 'b.txt']);
      expect(await store.list(StoragePath.parse('missing')), isEmpty);
    });

    test('failed stream write keeps previous file intact', () async {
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
    });
  });
}
