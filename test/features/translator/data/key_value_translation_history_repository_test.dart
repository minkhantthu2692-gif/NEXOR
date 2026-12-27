import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/features/translator/data/key_value_translation_history_repository.dart';
import 'package:universal_document_studio/features/translator/domain/translation_history_entry.dart';
import 'package:universal_document_studio/features/translator/domain/translator_exceptions.dart';

void main() {
  group('KeyValueTranslationHistoryRepository', () {
    late InMemoryKeyValueStore store;
    late KeyValueTranslationHistoryRepository repository;

    final entry = TranslationHistoryEntry(
      id: 'translation-1',
      sourceText: 'Hello world',
      translatedText: 'မင်္ဂလာပါ ကမ္ဘာ',
      sourceLanguageCode: 'auto',
      targetLanguageCode: 'my',
      promptLabel: 'Natural',
      promptInstruction: 'Translate naturally.',
      engineLabel: 'Gemini · gemini-test',
      createdAt: DateTime.utc(2026, 12, 27, 10, 30),
    );

    setUp(() {
      store = InMemoryKeyValueStore();
      repository = KeyValueTranslationHistoryRepository(store);
    });

    test('load returns an empty list when nothing is stored', () async {
      expect(await repository.load(), isEmpty);
    });

    test('save then load round-trips history as schema-versioned JSON',
        () async {
      await repository.save(<TranslationHistoryEntry>[entry]);

      final raw = await store
          .read(KeyValueTranslationHistoryRepository.defaultStorageKey);
      final payload = jsonDecode(raw!) as Map<String, Object?>;
      expect(payload['schemaVersion'], 1);
      expect((payload['entries']! as List<Object?>).single, isA<Map>());

      final loaded = await repository.load();
      expect(loaded, <TranslationHistoryEntry>[entry]);
    });

    test('rejects malformed payloads and unknown fields', () async {
      for (final raw in <String>[
        '{',
        jsonEncode(<String, Object?>{'schemaVersion': 1}),
        jsonEncode(<String, Object?>{
          'schemaVersion': 1,
          'entries': <Object?>[],
          'extra': true,
        }),
        jsonEncode(<String, Object?>{
          'schemaVersion': 1,
          'entries': <Object?>[
            <String, Object?>{
              'id': 'x',
              'sourceText': 'a',
              'translatedText': 'b',
              'sourceLanguageCode': 'en',
              'targetLanguageCode': 'my',
              'promptLabel': 'Natural',
              'promptInstruction': 'Translate.',
              'engineLabel': 'Model',
              'createdAt': '2026-12-27T10:30:00.000Z',
              'unknown': 'field',
            },
          ],
        }),
      ]) {
        await store.write(
          KeyValueTranslationHistoryRepository.defaultStorageKey,
          raw,
        );
        await expectLater(
          repository.load(),
          throwsA(isA<InvalidTranslationDataException>()),
        );
      }
    });

    test('rejects unsupported schema versions without overwriting them',
        () async {
      const raw = '{"schemaVersion":2,"entries":[]}';
      await store.write(
        KeyValueTranslationHistoryRepository.defaultStorageKey,
        raw,
      );

      await expectLater(
        repository.load(),
        throwsA(
          isA<UnsupportedTranslationSchemaException>()
              .having((error) => error.foundVersion, 'foundVersion', 2)
              .having((error) => error.supportedVersion, 'supportedVersion', 1),
        ),
      );
      expect(
        await store.read(
          KeyValueTranslationHistoryRepository.defaultStorageKey,
        ),
        raw,
      );
    });
  });
}
