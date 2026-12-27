import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/settings/domain/app_settings.dart';
import 'package:universal_document_studio/features/settings/domain/settings_exceptions.dart';

void main() {
  group('KeyValueSettingsRepository', () {
    late InMemoryKeyValueStore store;
    late KeyValueSettingsRepository repository;

    const customSettings = AppSettings(
      themeMode: AppThemeMode.dark,
      dynamicColorEnabled: true,
      customColorEnabled: true,
      customColorPaletteId: 'teal',
      hapticsEnabled: false,
      animationsEnabled: false,
    );

    setUp(() {
      store = InMemoryKeyValueStore();
      repository = KeyValueSettingsRepository(store);
    });

    test('load returns defaults when nothing has been saved', () async {
      expect(await repository.load(), const AppSettings.defaults());
    });

    test('save writes schema-versioned JSON under the default key', () async {
      await repository.save(customSettings);

      final raw =
          await store.read(KeyValueSettingsRepository.defaultStorageKey);
      final payload = jsonDecode(raw as String) as Map<String, Object?>;

      expect(
        payload,
        equals(<String, Object?>{
          'schemaVersion': 1,
          'themeMode': 'dark',
          'dynamicColorEnabled': true,
          'customColorEnabled': true,
          'customColorPaletteId': 'teal',
          'hapticsEnabled': false,
          'animationsEnabled': false,
          'translatorInputLimit': 6000,
        }),
      );
    });

    test('save then load round-trips all settings', () async {
      await repository.save(customSettings);

      expect(await repository.load(), customSettings);
    });

    test('save replaces previously persisted settings', () async {
      await repository.save(customSettings);
      final lightSettings = customSettings.copyWith(
        themeMode: AppThemeMode.light,
        dynamicColorEnabled: false,
      );

      await repository.save(lightSettings);

      expect(await repository.load(), lightSettings);
    });

    test('missing fields within current schema fall back to defaults',
        () async {
      await store.write(
        KeyValueSettingsRepository.defaultStorageKey,
        jsonEncode(<String, Object?>{'schemaVersion': 1, 'themeMode': 'light'}),
      );

      final loaded = await repository.load();

      expect(
        loaded,
        const AppSettings.defaults().copyWith(themeMode: AppThemeMode.light),
      );
    });

    test('supports a custom storage key without affecting the default key',
        () async {
      final custom = KeyValueSettingsRepository(store, storageKey: 'other');
      await repository.save(customSettings);

      await custom.save(customSettings.copyWith(themeMode: AppThemeMode.light));

      expect(await repository.load(), customSettings);
      expect(
        await custom.load(),
        customSettings.copyWith(themeMode: AppThemeMode.light),
      );
    });

    test('rejects malformed JSON with a typed error', () async {
      await store.write(KeyValueSettingsRepository.defaultStorageKey, '{');

      await expectLater(
        repository.load(),
        throwsA(isA<InvalidSettingsException>()),
      );
    });

    test('rejects a non-object payload', () async {
      await store.write(
        KeyValueSettingsRepository.defaultStorageKey,
        jsonEncode(<Object?>['dark']),
      );

      await expectLater(
        repository.load(),
        throwsA(isA<InvalidSettingsException>()),
      );
    });

    test('rejects a missing or non-integer schema version', () async {
      for (final payload in <Map<String, Object?>>[
        <String, Object?>{'themeMode': 'dark'},
        <String, Object?>{'schemaVersion': '1', 'themeMode': 'dark'},
      ]) {
        await store.write(
          KeyValueSettingsRepository.defaultStorageKey,
          jsonEncode(payload),
        );

        await expectLater(
          repository.load(),
          throwsA(isA<InvalidSettingsException>()),
        );
      }
    });

    test('rejects unsupported schema versions without overwriting them',
        () async {
      final rawFuture = jsonEncode(<String, Object?>{
        'schemaVersion': 2,
        'themeMode': 'dark',
      });
      await store.write(
        KeyValueSettingsRepository.defaultStorageKey,
        rawFuture,
      );

      await expectLater(
        repository.load(),
        throwsA(
          isA<UnsupportedSettingsSchemaException>()
              .having((error) => error.foundVersion, 'foundVersion', 2)
              .having((error) => error.supportedVersion, 'supportedVersion', 1),
        ),
      );
      expect(
        await store.read(KeyValueSettingsRepository.defaultStorageKey),
        rawFuture,
      );
    });

    test('rejects unknown theme mode values', () async {
      await store.write(
        KeyValueSettingsRepository.defaultStorageKey,
        jsonEncode(<String, Object?>{
          'schemaVersion': 1,
          'themeMode': 'midnight',
        }),
      );

      await expectLater(
        repository.load(),
        throwsA(isA<InvalidSettingsException>()),
      );
    });

    test('rejects non-boolean toggle values', () async {
      for (final key in <String>[
        'dynamicColorEnabled',
        'hapticsEnabled',
        'animationsEnabled',
      ]) {
        await store.write(
          KeyValueSettingsRepository.defaultStorageKey,
          jsonEncode(<String, Object?>{
            'schemaVersion': 1,
            key: 'yes',
          }),
        );

        await expectLater(
          repository.load(),
          throwsA(isA<InvalidSettingsException>()),
        );
      }
    });

    test('rejects unknown or non-string custom palette values', () async {
      for (final value in <Object?>[42, '', 'not-a-palette']) {
        await store.write(
          KeyValueSettingsRepository.defaultStorageKey,
          jsonEncode(<String, Object?>{
            'schemaVersion': 1,
            'customColorPaletteId': value,
          }),
        );

        await expectLater(
          repository.load(),
          throwsA(isA<InvalidSettingsException>()),
        );
      }
    });

    test('keeps the selected palette while custom color is disabled', () async {
      const settings = AppSettings(
        themeMode: AppThemeMode.system,
        dynamicColorEnabled: false,
        customColorEnabled: false,
        customColorPaletteId: 'berry',
        hapticsEnabled: true,
        animationsEnabled: true,
      );

      await repository.save(settings);

      expect(await repository.load(), settings);
    });

    test('rejects invalid translator input limit values', () async {
      for (final value in <Object?>[42, 50001, '6000', null]) {
        await store.write(
          KeyValueSettingsRepository.defaultStorageKey,
          jsonEncode(<String, Object?>{
            'schemaVersion': 1,
            'translatorInputLimit': value,
          }),
        );

        await expectLater(
          repository.load(),
          throwsA(isA<InvalidSettingsException>()),
        );
      }
    });

    test('rejects explicit null values for known fields', () async {
      await store.write(
        KeyValueSettingsRepository.defaultStorageKey,
        jsonEncode(<String, Object?>{
          'schemaVersion': 1,
          'hapticsEnabled': null,
        }),
      );

      await expectLater(
        repository.load(),
        throwsA(isA<InvalidSettingsException>()),
      );
    });

    test('typed errors expose stable toString prefixes', () async {
      await store.write(KeyValueSettingsRepository.defaultStorageKey, '{');

      try {
        await repository.load();
        fail('expected InvalidSettingsException');
      } on InvalidSettingsException catch (error) {
        expect(error.toString(), startsWith('SettingsException: '));
      }
    });
  });
}
