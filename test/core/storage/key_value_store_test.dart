import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/storage/storage.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';

void main() {
  group('InMemoryKeyValueStore', () {
    late KeyValueStore store;

    setUp(() {
      store = InMemoryKeyValueStore();
    });

    test('returns null for missing keys', () async {
      expect(await store.read('missing'), isNull);
    });

    test('writes, overwrites, and reads string values', () async {
      await store.write('theme', 'dark');
      expect(await store.read('theme'), 'dark');

      await store.write('theme', 'light');
      expect(await store.read('theme'), 'light');
    });

    test('rejects empty keys', () async {
      await expectLater(
        store.write('', 'value'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('deletes keys idempotently', () async {
      await store.write('a', '1');

      await store.delete('a');
      await store.delete('a');

      expect(await store.read('a'), isNull);
    });

    test('lists keys and clears all values', () async {
      await store.write('a', '1');
      await store.write('b', '2');

      final keys = await store.keys();
      expect(keys, {'a', 'b'});

      await store.clear();
      expect(await store.keys(), isEmpty);
      expect(await store.read('a'), isNull);
    });

    test('keys snapshot is unmodifiable', () async {
      await store.write('a', '1');
      final keys = await store.keys();

      expect(() => keys.add('b'), throwsUnsupportedError);
    });
  });
}
