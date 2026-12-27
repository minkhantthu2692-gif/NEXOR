import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/features/translator/data/key_value_custom_translation_prompt_repository.dart';
import 'package:universal_document_studio/features/translator/domain/custom_translation_prompt.dart';
import 'package:universal_document_studio/features/translator/domain/translator_exceptions.dart';

void main() {
  group('KeyValueCustomTranslationPromptRepository', () {
    late InMemoryKeyValueStore store;
    late KeyValueCustomTranslationPromptRepository repository;

    final prompt = CustomTranslationPrompt(
      id: 'translateprompt-1',
      label: 'Formal letter',
      instruction: 'Use a formal, polite letter style.',
      createdAt: DateTime.utc(2026, 12, 27, 11),
    );

    setUp(() {
      store = InMemoryKeyValueStore();
      repository = KeyValueCustomTranslationPromptRepository(store);
    });

    test('load returns an empty list when nothing is stored', () async {
      expect(await repository.load(), isEmpty);
    });

    test('save then load round-trips custom prompts', () async {
      await repository.save(<CustomTranslationPrompt>[prompt]);

      final raw = await store.read(
        KeyValueCustomTranslationPromptRepository.defaultStorageKey,
      );
      expect(jsonDecode(raw!)['schemaVersion'], 1);
      expect(await repository.load(), <CustomTranslationPrompt>[prompt]);
    });

    test('rejects malformed payloads and unsupported versions', () async {
      await store.write(
        KeyValueCustomTranslationPromptRepository.defaultStorageKey,
        jsonEncode(<String, Object?>{
          'schemaVersion': 2,
          'prompts': <Object?>[],
        }),
      );
      await expectLater(
        repository.load(),
        throwsA(isA<UnsupportedTranslationSchemaException>()),
      );

      await store.write(
        KeyValueCustomTranslationPromptRepository.defaultStorageKey,
        jsonEncode(<String, Object?>{
          'schemaVersion': 1,
          'prompts': <Object?>[
            <String, Object?>{
              'id': 'p1',
              'label': '',
              'instruction': 'x',
              'createdAt': '2026-12-27T11:00:00.000Z',
            },
          ],
        }),
      );
      await expectLater(
        repository.load(),
        throwsA(isA<InvalidTranslationDataException>()),
      );
    });
  });
}
