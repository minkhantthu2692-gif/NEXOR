import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/settings/application/settings_controller.dart';
import 'package:universal_document_studio/features/settings/domain/app_settings.dart';
import 'package:universal_document_studio/features/settings/domain/settings_exceptions.dart';
import 'package:universal_document_studio/features/settings/domain/settings_repository.dart';

final class _FakeSettingsRepository implements SettingsRepository {
  _FakeSettingsRepository({
    this.loadResult = const AppSettings.defaults(),
    this.loadError,
    this.onSave,
  });

  AppSettings loadResult;
  Object? loadError;
  Future<void> Function(AppSettings settings)? onSave;
  int loadCalls = 0;
  final List<AppSettings> saved = <AppSettings>[];

  @override
  Future<AppSettings> load() async {
    loadCalls++;
    final error = loadError;
    if (error != null) {
      throw error;
    }
    return loadResult;
  }

  @override
  Future<void> save(AppSettings settings) async {
    final callback = onSave;
    if (callback != null) {
      await callback(settings);
    }
    saved.add(settings);
  }
}

void main() {
  const customSettings = AppSettings(
    themeMode: AppThemeMode.dark,
    dynamicColorEnabled: true,
    customColorEnabled: true,
    customColorPaletteId: 'teal',
    hapticsEnabled: false,
    animationsEnabled: false,
  );

  group('SettingsController', () {
    test('starts loading with defaults and notifies through load', () async {
      final repository = _FakeSettingsRepository(loadResult: customSettings);
      final controller = SettingsController(repository);
      final statuses = <SettingsStatus>[];
      controller.addListener(() => statuses.add(controller.status));

      expect(controller.status, SettingsStatus.loading);
      expect(controller.settings, const AppSettings.defaults());
      expect(controller.isSaving, isFalse);

      await controller.load();

      expect(controller.status, SettingsStatus.ready);
      expect(controller.settings, customSettings);
      expect(controller.loadError, isNull);
      expect(statuses, [SettingsStatus.loading, SettingsStatus.ready]);
    });

    test('stores typed errors from a damaged settings payload', () async {
      final repository = _FakeSettingsRepository(
        loadError: const InvalidSettingsException('bad payload'),
      );
      final controller = SettingsController(repository);

      await controller.load();

      expect(controller.status, SettingsStatus.error);
      expect(controller.loadError, isA<InvalidSettingsException>());
      expect(controller.settings, const AppSettings.defaults());
    });

    test('stores typed errors from an unsupported schema version', () async {
      final repository = _FakeSettingsRepository(
        loadError: const UnsupportedSettingsSchemaException(
          foundVersion: 2,
          supportedVersion: 1,
        ),
      );
      final controller = SettingsController(repository);

      await controller.load();

      expect(controller.status, SettingsStatus.error);
      final error = controller.loadError;
      expect(error, isA<UnsupportedSettingsSchemaException>());
      expect(
        (error! as UnsupportedSettingsSchemaException).foundVersion,
        2,
      );
    });

    test('wraps unexpected load failures in a typed operation error', () async {
      final controller = SettingsController(
        _FakeSettingsRepository(loadError: StateError('unexpected')),
      );

      await controller.load();

      expect(controller.status, SettingsStatus.error);
      expect(controller.loadError, isA<SettingsOperationException>());
    });

    test('updates each setting and persists the new state', () async {
      final repository = _FakeSettingsRepository();
      final controller = SettingsController(repository);
      await controller.load();

      expect(await controller.setThemeMode(AppThemeMode.dark), isTrue);
      expect(await controller.setDynamicColorEnabled(true), isTrue);
      expect(await controller.setCustomColorEnabled(true), isTrue);
      expect(await controller.setCustomColorPaletteId('teal'), isTrue);
      expect(await controller.setHapticsEnabled(false), isTrue);
      expect(await controller.setAnimationsEnabled(false), isTrue);

      expect(controller.settings, customSettings);
      expect(repository.saved, hasLength(6));
      expect(repository.saved.last, customSettings);
    });

    test('sets and validates the translator input limit', () async {
      final repository = _FakeSettingsRepository();
      final controller = SettingsController(repository);
      await controller.load();

      expect(await controller.setTranslatorInputLimit(2500), isTrue);
      expect(controller.settings.translatorInputLimit, 2500);
      expect(repository.saved.single.translatorInputLimit, 2500);

      expect(await controller.setTranslatorInputLimit(99), isFalse);
      expect(await controller.setTranslatorInputLimit(50001), isFalse);
      expect(controller.settings.translatorInputLimit, 2500);
      expect(repository.saved, hasLength(1));
    });

    test('disabling custom color preserves the selected palette', () async {
      final repository = _FakeSettingsRepository();
      final controller = SettingsController(repository);
      await controller.load();

      expect(await controller.setCustomColorPaletteId('berry'), isTrue);
      expect(await controller.setCustomColorEnabled(true), isTrue);
      expect(await controller.setCustomColorEnabled(false), isTrue);

      expect(controller.settings.customColorEnabled, isFalse);
      expect(controller.settings.customColorPaletteId, 'berry');
    });

    test('rejects unknown palette IDs without saving', () async {
      final repository = _FakeSettingsRepository();
      final controller = SettingsController(repository);
      await controller.load();

      expect(await controller.setCustomColorPaletteId('unknown'), isFalse);

      expect(controller.settings.customColorPaletteId, 'purple');
      expect(repository.saved, isEmpty);
    });

    test('reverts optimistic changes when saving fails', () async {
      final repository = _FakeSettingsRepository(
        onSave: (_) async => throw const SettingsOperationException(
          'storage unavailable',
        ),
      );
      final controller = SettingsController(repository);
      await controller.load();

      final result = await controller.setThemeMode(AppThemeMode.dark);

      expect(result, isFalse);
      expect(controller.status, SettingsStatus.ready);
      expect(controller.settings, const AppSettings.defaults());
      expect(controller.saveError, isA<SettingsOperationException>());
      expect(controller.isSaving, isFalse);
      expect(repository.saved, isEmpty);
    });

    test('wraps unexpected save failures and reverts the change', () async {
      final repository = _FakeSettingsRepository(
        onSave: (_) async => throw StateError('unexpected'),
      );
      final controller = SettingsController(repository);
      await controller.load();

      final result = await controller.setHapticsEnabled(false);

      expect(result, isFalse);
      expect(controller.settings, const AppSettings.defaults());
      expect(controller.saveError, isA<SettingsOperationException>());
    });

    test('ignores updates while loading or in error state', () async {
      final repository = _FakeSettingsRepository(
        loadError: const InvalidSettingsException('bad payload'),
      );
      final controller = SettingsController(repository);

      expect(await controller.setThemeMode(AppThemeMode.dark), isFalse);

      await controller.load();

      expect(await controller.setThemeMode(AppThemeMode.dark), isFalse);
      expect(repository.saved, isEmpty);
    });

    test('resetToDefaults recovers from a load error', () async {
      final repository = _FakeSettingsRepository(
        loadError: const InvalidSettingsException('bad payload'),
      );
      final controller = SettingsController(repository);
      await controller.load();
      expect(controller.status, SettingsStatus.error);

      final result = await controller.resetToDefaults();

      expect(result, isTrue);
      expect(controller.status, SettingsStatus.ready);
      expect(controller.settings, const AppSettings.defaults());
      expect(controller.loadError, isNull);
      expect(controller.saveError, isNull);
      expect(repository.saved, [const AppSettings.defaults()]);
    });

    test('resetToDefaults reports save failures without leaving error',
        () async {
      final repository = _FakeSettingsRepository(
        loadError: const InvalidSettingsException('bad payload'),
      );
      final controller = SettingsController(repository);
      await controller.load();
      repository.onSave =
          (_) async => throw const SettingsOperationException('cannot write');

      final result = await controller.resetToDefaults();

      expect(result, isFalse);
      expect(controller.status, SettingsStatus.error);
      expect(controller.saveError, isA<SettingsOperationException>());
      expect(controller.isSaving, isFalse);
    });

    test('stops notifying and ignores calls after dispose', () async {
      final repository = _FakeSettingsRepository();
      final controller = SettingsController(repository);
      await controller.load();
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.dispose();

      expect(await controller.setThemeMode(AppThemeMode.dark), isFalse);
      expect(notifications, 0);
      expect(repository.saved, isEmpty);
    });
  });
}
