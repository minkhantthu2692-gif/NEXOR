import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:universal_document_studio/core/storage/key_value_store.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/settings/domain/app_settings.dart';
import 'package:universal_document_studio/platform/storage/shared_preferences_key_value_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharedPreferencesKeyValueStore', () {
    late KeyValueStore store;

    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      store = SharedPreferencesKeyValueStore();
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

    test('keeps values isolated by key', () async {
      await store.write('a', '1');
      await store.write('b', '2');

      expect(await store.read('a'), '1');
      expect(await store.read('b'), '2');
    });

    test('deletes keys idempotently', () async {
      await store.write('a', '1');

      await store.delete('a');
      await store.delete('a');

      expect(await store.read('a'), isNull);
      expect(await store.keys(), isEmpty);
    });

    test('lists stored keys', () async {
      await store.write('a', '1');
      await store.write('b', '2');

      expect(await store.keys(), equals(<String>{'a', 'b'}));
    });

    test('clears all stored keys', () async {
      await store.write('a', '1');
      await store.write('b', '2');

      await store.clear();

      expect(await store.keys(), isEmpty);
      expect(await store.read('a'), isNull);
      expect(await store.read('b'), isNull);
    });

    test('preserves structured and unicode string payloads', () async {
      const payload = '{"note":"日本語\\nline","items":["a","b"]}';

      await store.write('payload', payload);

      expect(await store.read('payload'), payload);
    });

    test('persists across store instances sharing the platform backend',
        () async {
      await store.write('theme', 'dark');

      final reopened = SharedPreferencesKeyValueStore();

      expect(await reopened.read('theme'), 'dark');
      expect(await reopened.keys(), equals(<String>{'theme'}));
    });

    test('backs settings repository round-trip through the platform fake',
        () async {
      const settings = AppSettings(
        themeMode: AppThemeMode.dark,
        dynamicColorEnabled: true,
        customColorEnabled: true,
        customColorPaletteId: 'teal',
        hapticsEnabled: false,
        animationsEnabled: false,
      );
      final repository = KeyValueSettingsRepository(store);

      await repository.save(settings);

      final reopenedRepository = KeyValueSettingsRepository(
        SharedPreferencesKeyValueStore(),
      );
      expect(await reopenedRepository.load(), settings);
    });
  });
}
