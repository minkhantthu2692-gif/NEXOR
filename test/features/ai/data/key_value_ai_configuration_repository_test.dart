import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/ai/domain/ai_api_key_metadata.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration.dart';
import 'package:universal_document_studio/features/ai/domain/ai_configuration_exceptions.dart';
import 'package:universal_document_studio/features/ai/domain/ai_model.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider.dart';
import 'package:universal_document_studio/features/ai/domain/ai_task.dart';

void main() {
  group('KeyValueAiConfigurationRepository', () {
    late InMemoryKeyValueStore store;
    late KeyValueAiConfigurationRepository repository;

    final checkedAt = DateTime.utc(2026, 12, 27, 10, 30);
    final gemini = AiProvider(
      id: 'provider-gemini',
      type: AiProviderType.gemini,
      label: 'Gemini',
    );
    final custom = AiProvider(
      id: 'provider-custom',
      type: AiProviderType.openAiCompatible,
      label: 'Local models',
      baseUrl: 'https://models.example.com/v1',
    );
    final globalRef = AiModelRef(
      providerId: 'provider-gemini',
      modelId: 'gemini-pro',
    );
    final localRef = AiModelRef(
      providerId: 'provider-custom',
      modelId: 'local-model',
    );
    final fullConfig = AiConfiguration(
      providers: <AiProvider>[gemini, custom],
      apiKeys: <AiApiKeyMetadata>[
        AiApiKeyMetadata(
          id: 'key-gemini',
          providerId: 'provider-gemini',
          label: 'Primary',
        ),
        AiApiKeyMetadata(
          id: 'key-custom',
          providerId: custom.id,
          label: 'Local',
          status: AiKeyHealthStatus.healthy,
          checkedAt: checkedAt,
        ),
      ],
      defaultModel: globalRef,
      taskOverrides: <AiTask, AiModelRef>{
        AiTask.assistant: localRef,
        AiTask.translator: globalRef,
      },
    );

    setUp(() {
      store = InMemoryKeyValueStore();
      repository = KeyValueAiConfigurationRepository(store);
    });

    test('load returns an empty configuration when nothing is stored',
        () async {
      expect(await repository.load(), AiConfiguration.empty());
    });

    test('save writes schema-versioned non-secret JSON under the default key',
        () async {
      await repository.save(fullConfig);

      final raw =
          await store.read(KeyValueAiConfigurationRepository.defaultStorageKey);
      final payload = jsonDecode(raw!) as Map<String, Object?>;

      expect(payload['schemaVersion'], 1);
      expect(
        payload['providers'],
        equals(<Object?>[
          <String, Object?>{
            'id': 'provider-gemini',
            'type': 'gemini',
            'label': 'Gemini',
          },
          <String, Object?>{
            'id': 'provider-custom',
            'type': 'openAiCompatible',
            'label': 'Local models',
            'baseUrl': 'https://models.example.com/v1',
          },
        ]),
      );
      expect(
        payload['apiKeys'],
        equals(<Object?>[
          <String, Object?>{
            'id': 'key-gemini',
            'providerId': 'provider-gemini',
            'label': 'Primary',
            'status': 'untested',
          },
          <String, Object?>{
            'id': 'key-custom',
            'providerId': 'provider-custom',
            'label': 'Local',
            'status': 'healthy',
            'checkedAt': '2026-12-27T10:30:00.000Z',
          },
        ]),
      );
      expect(
        payload['defaultModel'],
        equals(<String, Object?>{
          'providerId': 'provider-gemini',
          'modelId': 'gemini-pro',
        }),
      );
      expect(
        payload['taskOverrides'],
        equals(<String, Object?>{
          'assistant': <String, Object?>{
            'providerId': 'provider-custom',
            'modelId': 'local-model',
          },
          'translator': <String, Object?>{
            'providerId': 'provider-gemini',
            'modelId': 'gemini-pro',
          },
        }),
      );
      expect(raw, isNot(contains('apiKeyValue')));
    });

    test('save then load round-trips all fields', () async {
      await repository.save(fullConfig);

      final loaded = await repository.load();

      expect(loaded, fullConfig);
      expect(loaded.effectiveModelFor(AiTask.assistant), localRef);
      expect(loaded.effectiveModelFor(AiTask.editor), globalRef);
    });

    test('save writes minimal optional fields for an empty configuration',
        () async {
      await repository.save(AiConfiguration.empty());

      final raw =
          await store.read(KeyValueAiConfigurationRepository.defaultStorageKey);
      expect(
        jsonDecode(raw!),
        equals(<String, Object?>{
          'schemaVersion': 1,
          'providers': <Object?>[],
          'apiKeys': <Object?>[],
          'taskOverrides': <String, Object?>{},
        }),
      );
      expect(await repository.load(), AiConfiguration.empty());
    });

    test('supports a custom storage key without touching the default',
        () async {
      final customRepository = KeyValueAiConfigurationRepository(
        store,
        storageKey: 'other.ai.configuration',
      );

      await customRepository.save(fullConfig);

      expect(await repository.load(), AiConfiguration.empty());
      expect(await customRepository.load(), fullConfig);
    });

    test('rejects malformed JSON and non-object payloads', () async {
      for (final raw in <String>['{', '[]', '"text"', 'null']) {
        await store.write(
          KeyValueAiConfigurationRepository.defaultStorageKey,
          raw,
        );
        await expectLater(
          repository.load(),
          throwsA(isA<InvalidAiConfigurationException>()),
          reason: raw,
        );
      }
    });

    test('rejects missing or invalid schema versions before reading fields',
        () async {
      for (final payload in <Map<String, Object?>>[
        <String, Object?>{},
        <String, Object?>{
          'schemaVersion': '1',
          'providers': <Object?>[],
          'apiKeys': <Object?>[],
          'taskOverrides': <String, Object?>{},
        },
      ]) {
        await store.write(
          KeyValueAiConfigurationRepository.defaultStorageKey,
          jsonEncode(payload),
        );
        await expectLater(
          repository.load(),
          throwsA(isA<InvalidAiConfigurationException>()),
        );
      }
    });

    test('rejects unsupported schema versions without overwriting them',
        () async {
      final raw = jsonEncode(<String, Object?>{
        'schemaVersion': 2,
        'providers': <Object?>[],
        'apiKeys': <Object?>[],
        'taskOverrides': <String, Object?>{},
      });
      await store.write(
        KeyValueAiConfigurationRepository.defaultStorageKey,
        raw,
      );

      await expectLater(
        repository.load(),
        throwsA(
          isA<UnsupportedAiConfigurationSchemaException>()
              .having((error) => error.foundVersion, 'foundVersion', 2)
              .having((error) => error.supportedVersion, 'supportedVersion', 1),
        ),
      );
      expect(
        await store.read(KeyValueAiConfigurationRepository.defaultStorageKey),
        raw,
      );
    });

    test('rejects unknown fields at every object level', () async {
      final valid = <String, Object?>{
        'schemaVersion': 1,
        'providers': <Object?>[
          <String, Object?>{
            'id': 'provider',
            'type': 'gemini',
            'label': 'Gemini',
          },
        ],
        'apiKeys': <Object?>[
          <String, Object?>{
            'id': 'key',
            'providerId': 'provider',
            'label': 'Key',
            'status': 'untested',
          },
        ],
        'defaultModel': <String, Object?>{
          'providerId': 'provider',
          'modelId': 'model',
        },
        'taskOverrides': <String, Object?>{
          'assistant': <String, Object?>{
            'providerId': 'provider',
            'modelId': 'model',
          },
        },
      };

      final cases = <Map<String, Object?>>[
        <String, Object?>{...valid, 'extra': true},
        <String, Object?>{
          ...valid,
          'providers': <Object?>[
            <String, Object?>{
              'id': 'provider',
              'type': 'gemini',
              'label': 'Gemini',
              'extra': true,
            },
          ],
        },
        <String, Object?>{
          ...valid,
          'apiKeys': <Object?>[
            <String, Object?>{
              'id': 'key',
              'providerId': 'provider',
              'label': 'Key',
              'status': 'untested',
              'extra': true,
            },
          ],
        },
        <String, Object?>{
          ...valid,
          'defaultModel': <String, Object?>{
            'providerId': 'provider',
            'modelId': 'model',
            'extra': true,
          },
        },
        <String, Object?>{
          ...valid,
          'taskOverrides': <String, Object?>{
            'assistant': <String, Object?>{
              'providerId': 'provider',
              'modelId': 'model',
              'extra': true,
            },
          },
        },
      ];

      for (final payload in cases) {
        await store.write(
          KeyValueAiConfigurationRepository.defaultStorageKey,
          jsonEncode(payload),
        );
        await expectLater(
          repository.load(),
          throwsA(isA<InvalidAiConfigurationException>()),
        );
      }
    });

    test('rejects damaged provider, key, and override entries', () async {
      final cases = <Map<String, Object?>>[
        <String, Object?>{'schemaVersion': 1},
        <String, Object?>{
          'schemaVersion': 1,
          'providers': 'not a list',
          'apiKeys': <Object?>[],
          'taskOverrides': <String, Object?>{},
        },
        <String, Object?>{
          'schemaVersion': 1,
          'providers': <Object?>[
            <String, Object?>{
              'id': 'provider',
              'type': 'unknown',
              'label': 'Provider',
            },
          ],
          'apiKeys': <Object?>[],
          'taskOverrides': <String, Object?>{},
        },
        <String, Object?>{
          'schemaVersion': 1,
          'providers': <Object?>[
            <String, Object?>{
              'id': 'provider',
              'type': 'openAiCompatible',
              'label': 'Custom',
            },
          ],
          'apiKeys': <Object?>[],
          'taskOverrides': <String, Object?>{},
        },
        <String, Object?>{
          'schemaVersion': 1,
          'providers': <Object?>[],
          'apiKeys': <Object?>[
            <String, Object?>{
              'id': 'key',
              'providerId': 'provider',
              'label': 'Key',
              'status': 'unknown',
            },
          ],
          'taskOverrides': <String, Object?>{},
        },
        <String, Object?>{
          'schemaVersion': 1,
          'providers': <Object?>[],
          'apiKeys': <Object?>[],
          'taskOverrides': <String, Object?>{'unknown': <String, Object?>{}},
        },
        <String, Object?>{
          'schemaVersion': 1,
          'providers': <Object?>[],
          'apiKeys': <Object?>[],
          'defaultModel': <String, Object?>{
            'providerId': 'provider',
            'modelId': 'model',
          },
          'taskOverrides': <String, Object?>{},
        },
      ];

      for (final payload in cases) {
        await store.write(
          KeyValueAiConfigurationRepository.defaultStorageKey,
          jsonEncode(payload),
        );
        await expectLater(
          repository.load(),
          throwsA(isA<InvalidAiConfigurationException>()),
        );
      }
    });

    test('rejects non-UTC or invalid check timestamps', () async {
      for (final timestamp in <String>[
        '2026-12-27T10:30:00',
        '2026-12-27T10:30:00+02:00',
        'not-a-dateZ',
      ]) {
        await store.write(
          KeyValueAiConfigurationRepository.defaultStorageKey,
          jsonEncode(<String, Object?>{
            'schemaVersion': 1,
            'providers': <Object?>[
              <String, Object?>{
                'id': 'provider',
                'type': 'gemini',
                'label': 'Gemini',
              },
            ],
            'apiKeys': <Object?>[
              <String, Object?>{
                'id': 'key',
                'providerId': 'provider',
                'label': 'Key',
                'status': 'healthy',
                'checkedAt': timestamp,
              },
            ],
            'taskOverrides': <String, Object?>{},
          }),
        );
        await expectLater(
          repository.load(),
          throwsA(isA<InvalidAiConfigurationException>()),
          reason: timestamp,
        );
      }
    });
  });
}
