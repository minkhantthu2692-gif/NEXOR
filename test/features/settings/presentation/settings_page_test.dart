import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_secret_store.dart';
import 'package:universal_document_studio/core/theme/color_palettes.dart';
import 'package:universal_document_studio/core/theme/dynamic_color.dart';
import 'package:universal_document_studio/design_system/design_system.dart';
import 'package:universal_document_studio/features/ai/data/http_ai_provider_gateway.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_highlight_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_note_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_repository.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/settings/domain/app_settings.dart';
import 'package:universal_document_studio/features/settings/domain/settings_exceptions.dart';
import 'package:universal_document_studio/features/settings/domain/settings_repository.dart';
import 'package:universal_document_studio/features/settings/presentation/settings_page.dart';
import 'package:universal_document_studio/features/translator/data/key_value_custom_translation_prompt_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_translation_history_repository.dart';

import '../../../support/dynamic_color_fixtures.dart';

final class _FakeDynamicColorSource implements DynamicColorSource {
  _FakeDynamicColorSource(this.palettes);

  final DynamicColorPalettes? palettes;
  int readCount = 0;

  @override
  Future<DynamicColorPalettes?> readPalettes() async {
    readCount++;
    return palettes;
  }
}

final class _PendingLoadRepository implements SettingsRepository {
  final Completer<AppSettings> loadCompleter = Completer<AppSettings>();

  @override
  Future<AppSettings> load() => loadCompleter.future;

  @override
  Future<void> save(AppSettings settings) async {}
}

final class _FailingSaveRepository implements SettingsRepository {
  @override
  Future<AppSettings> load() async => const AppSettings.defaults();

  @override
  Future<void> save(AppSettings settings) async {
    throw const SettingsOperationException('storage unavailable');
  }
}

void main() {
  const customSettings = AppSettings(
    themeMode: AppThemeMode.dark,
    dynamicColorEnabled: false,
    customColorEnabled: false,
    customColorPaletteId: ColorPalettes.defaultPaletteId,
    hapticsEnabled: false,
    animationsEnabled: false,
  );

  void useCompactViewport(
    WidgetTester tester, {
    Size size = const Size(480, 800),
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> settleUi(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> pumpApp(
    WidgetTester tester,
    SettingsRepository repository, {
    DynamicColorSource dynamicColorSource =
        const UnsupportedDynamicColorSource(),
    Size viewport = const Size(480, 800),
  }) async {
    useCompactViewport(tester, size: viewport);
    await tester.pumpWidget(
      NexorApp(
        settingsRepository: repository,
        aiConfigurationRepository: KeyValueAiConfigurationRepository(
          InMemoryKeyValueStore(),
        ),
        secretStore: InMemorySecretStore(),
        aiProviderGateway: const HttpAiProviderGateway(),
        documentRepository: FileStoreDocumentRepository(
          InMemoryFileStore(),
        ),
        documentNoteRepository: FileStoreDocumentNoteRepository(
          InMemoryFileStore(),
        ),
        documentHighlightRepository: FileStoreDocumentHighlightRepository(
          InMemoryFileStore(),
        ),
        translationHistoryRepository: KeyValueTranslationHistoryRepository(
          InMemoryKeyValueStore(),
        ),
        customTranslationPromptRepository:
            KeyValueCustomTranslationPromptRepository(
          InMemoryKeyValueStore(),
        ),
        dynamicColorSource: dynamicColorSource,
      ),
    );
    await settleUi(tester);
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.text('Settings'));
    await settleUi(tester);
  }

  SwitchListTile switchTile(WidgetTester tester, Key key) {
    return tester.widget<SwitchListTile>(find.byKey(key));
  }

  SegmentedButton<AppThemeMode> themeSelector(WidgetTester tester) {
    return tester.widget<SegmentedButton<AppThemeMode>>(
      find.byKey(SettingsPage.themeModeSelectorKey),
    );
  }

  testWidgets('applies a persisted theme mode on startup', (tester) async {
    final store = InMemoryKeyValueStore();
    await KeyValueSettingsRepository(store).save(customSettings);

    await pumpApp(tester, KeyValueSettingsRepository(store));

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets(
      'settings screen shows current values and disables dynamic '
      'color when unavailable', (tester) async {
    final store = InMemoryKeyValueStore();
    await KeyValueSettingsRepository(store).save(
      const AppSettings(
        themeMode: AppThemeMode.light,
        dynamicColorEnabled: true,
        customColorEnabled: false,
        customColorPaletteId: ColorPalettes.defaultPaletteId,
        hapticsEnabled: false,
        animationsEnabled: true,
      ),
    );

    await pumpApp(tester, KeyValueSettingsRepository(store));
    await openSettings(tester);

    expect(themeSelector(tester).selected, {AppThemeMode.light});
    expect(switchTile(tester, SettingsPage.hapticsSwitchKey).value, isFalse);
    expect(switchTile(tester, SettingsPage.animationsSwitchKey).value, isTrue);

    final dynamicColor = switchTile(
      tester,
      SettingsPage.dynamicColorSwitchKey,
    );
    expect(dynamicColor.value, isFalse);
    expect(dynamicColor.onChanged, isNull);
    expect(find.textContaining('Not available on this device'), findsOneWidget);
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme
          ?.colorScheme
          .primary,
      NexorColors.lightScheme().primary,
    );
  });

  testWidgets('enables dynamic color and applies wallpaper schemes', (
    tester,
  ) async {
    final store = InMemoryKeyValueStore();
    final repository = KeyValueSettingsRepository(store);
    final palettes = testDynamicColorPalettes();
    final source = _FakeDynamicColorSource(palettes);
    await pumpApp(tester, repository, dynamicColorSource: source);
    await openSettings(tester);

    expect(source.readCount, 1);
    expect(
      switchTile(tester, SettingsPage.dynamicColorSwitchKey).onChanged,
      isNotNull,
    );
    expect(find.text('Use colors from your wallpaper.'), findsOneWidget);
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme
          ?.colorScheme
          .primary,
      NexorColors.lightScheme().primary,
    );

    await tester.tap(find.byKey(SettingsPage.dynamicColorSwitchKey));
    await settleUi(tester);

    expect(
      switchTile(tester, SettingsPage.dynamicColorSwitchKey).value,
      isTrue,
    );
    expect((await repository.load()).dynamicColorEnabled, isTrue);
    final dynamicApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(dynamicApp.theme?.colorScheme.primary, Color(palettes.primary[4]));
    expect(
      dynamicApp.darkTheme?.colorScheme.primary,
      Color(palettes.primary[8]),
    );
    expect(
      dynamicApp.theme?.colorScheme.surface,
      isNot(NexorColors.lightScheme().surface),
    );

    await tester.tap(find.byKey(SettingsPage.dynamicColorSwitchKey));
    await settleUi(tester);

    expect((await repository.load()).dynamicColorEnabled, isFalse);
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme
          ?.colorScheme
          .primary,
      NexorColors.lightScheme().primary,
    );
  });

  testWidgets('applies persisted dynamic color after async availability load', (
    tester,
  ) async {
    final store = InMemoryKeyValueStore();
    final palettes = testDynamicColorPalettes();
    await KeyValueSettingsRepository(store).save(
      const AppSettings(
        themeMode: AppThemeMode.dark,
        dynamicColorEnabled: true,
        customColorEnabled: false,
        customColorPaletteId: ColorPalettes.defaultPaletteId,
        hapticsEnabled: true,
        animationsEnabled: true,
      ),
    );

    await pumpApp(
      tester,
      KeyValueSettingsRepository(store),
      dynamicColorSource: _FakeDynamicColorSource(palettes),
    );

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(app.theme?.colorScheme.primary, Color(palettes.primary[4]));
    expect(app.darkTheme?.colorScheme.primary, Color(palettes.primary[8]));

    await openSettings(tester);
    expect(
      switchTile(tester, SettingsPage.dynamicColorSwitchKey).value,
      isTrue,
    );
  });

  testWidgets('custom color list is hidden by default and reveals on enable',
      (tester) async {
    final repository = KeyValueSettingsRepository(InMemoryKeyValueStore());
    await pumpApp(tester, repository);
    await openSettings(tester);

    expect(
      switchTile(tester, SettingsPage.customColorSwitchKey).value,
      isFalse,
    );
    expect(find.byKey(SettingsPage.customColorPreviewKey), findsOneWidget);
    expect(find.textContaining('Selected: Purple'), findsOneWidget);
    expect(find.byKey(SettingsPage.paletteListKey), findsNothing);
    expect(find.byKey(SettingsPage.paletteRowKey('purple')), findsNothing);

    await tester.tap(find.byKey(SettingsPage.customColorSwitchKey));
    await settleUi(tester);

    expect(
      switchTile(tester, SettingsPage.customColorSwitchKey).value,
      isTrue,
    );
    expect(find.byKey(SettingsPage.paletteListKey), findsOneWidget);
    for (final palette in ColorPalettes.builtIn) {
      expect(
        find.byKey(SettingsPage.paletteRowKey(palette.id)),
        findsOneWidget,
      );
    }
    expect(
      tester
          .widget<ListTile>(find.byKey(SettingsPage.paletteRowKey('purple')))
          .selected,
      isTrue,
    );
    expect((await repository.load()).customColorEnabled, isTrue);
  });

  testWidgets('selecting a palette applies seed schemes and persists', (
    tester,
  ) async {
    final repository = KeyValueSettingsRepository(InMemoryKeyValueStore());
    await pumpApp(tester, repository);
    await openSettings(tester);

    await tester.tap(find.byKey(SettingsPage.customColorSwitchKey));
    await settleUi(tester);
    await tester.tap(find.byKey(SettingsPage.paletteRowKey('blue')));
    await settleUi(tester);

    final palette = ColorPalettes.byId('blue');
    final expectedLight = ColorScheme.fromSeed(
      seedColor: Color(palette.seedColor),
      brightness: Brightness.light,
    );
    final expectedDark = ColorScheme.fromSeed(
      seedColor: Color(palette.seedColor),
      brightness: Brightness.dark,
    );
    final loaded = await repository.load();
    expect(loaded.customColorEnabled, isTrue);
    expect(loaded.customColorPaletteId, 'blue');

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.colorScheme.primary, expectedLight.primary);
    expect(app.darkTheme?.colorScheme.primary, expectedDark.primary);
    expect(
      tester
          .widget<ListTile>(find.byKey(SettingsPage.paletteRowKey('blue')))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<ListTile>(find.byKey(SettingsPage.paletteRowKey('purple')))
          .selected,
      isFalse,
    );
  });

  testWidgets('disabling custom color hides the list and keeps the palette',
      (tester) async {
    final store = InMemoryKeyValueStore();
    final repository = KeyValueSettingsRepository(store);
    await repository.save(
      const AppSettings(
        themeMode: AppThemeMode.system,
        dynamicColorEnabled: false,
        customColorEnabled: true,
        customColorPaletteId: 'green',
        hapticsEnabled: true,
        animationsEnabled: true,
      ),
    );
    await pumpApp(tester, repository);
    await openSettings(tester);

    expect(find.byKey(SettingsPage.paletteListKey), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(find.byKey(SettingsPage.paletteRowKey('green')))
          .selected,
      isTrue,
    );
    final green = ColorPalettes.byId('green');
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme
          ?.colorScheme
          .primary,
      ColorScheme.fromSeed(
        seedColor: Color(green.seedColor),
        brightness: Brightness.light,
      ).primary,
    );

    await tester.tap(find.byKey(SettingsPage.customColorSwitchKey));
    await settleUi(tester);

    expect(find.byKey(SettingsPage.paletteListKey), findsNothing);
    expect(find.byKey(SettingsPage.paletteRowKey('green')), findsNothing);
    expect(find.byKey(SettingsPage.customColorPreviewKey), findsOneWidget);
    expect(find.textContaining('Selected: Green'), findsOneWidget);
    final disabled = await repository.load();
    expect(disabled.customColorEnabled, isFalse);
    expect(disabled.customColorPaletteId, 'green');
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme
          ?.colorScheme
          .primary,
      NexorColors.lightScheme().primary,
    );

    await tester.tap(find.byKey(SettingsPage.customColorSwitchKey));
    await settleUi(tester);

    expect(find.byKey(SettingsPage.paletteListKey), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(find.byKey(SettingsPage.paletteRowKey('green')))
          .selected,
      isTrue,
    );
    expect((await repository.load()).customColorPaletteId, 'green');
  });

  testWidgets('dynamic color and custom color preserve each other state', (
    tester,
  ) async {
    final store = InMemoryKeyValueStore();
    final repository = KeyValueSettingsRepository(store);
    final palettes = testDynamicColorPalettes();
    await repository.save(
      const AppSettings(
        themeMode: AppThemeMode.system,
        dynamicColorEnabled: false,
        customColorEnabled: true,
        customColorPaletteId: 'coral',
        hapticsEnabled: true,
        animationsEnabled: true,
      ),
    );
    await pumpApp(
      tester,
      repository,
      dynamicColorSource: _FakeDynamicColorSource(palettes),
    );
    final coral = ColorPalettes.byId('coral');
    final coralPrimary = ColorScheme.fromSeed(
      seedColor: Color(coral.seedColor),
      brightness: Brightness.light,
    ).primary;
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme
          ?.colorScheme
          .primary,
      coralPrimary,
    );

    await openSettings(tester);
    await tester.tap(find.byKey(SettingsPage.dynamicColorSwitchKey));
    await settleUi(tester);

    expect(find.textContaining('Dynamic color is active'), findsOneWidget);
    expect(find.textContaining('Coral'), findsWidgets);
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme
          ?.colorScheme
          .primary,
      Color(palettes.primary[4]),
    );
    final withDynamic = await repository.load();
    expect(withDynamic.dynamicColorEnabled, isTrue);
    expect(withDynamic.customColorEnabled, isTrue);
    expect(withDynamic.customColorPaletteId, 'coral');

    await tester.tap(find.byKey(SettingsPage.dynamicColorSwitchKey));
    await settleUi(tester);

    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme
          ?.colorScheme
          .primary,
      coralPrimary,
    );
    final withoutDynamic = await repository.load();
    expect(withoutDynamic.dynamicColorEnabled, isFalse);
    expect(withoutDynamic.customColorEnabled, isTrue);
    expect(withoutDynamic.customColorPaletteId, 'coral');
  });

  testWidgets('custom color applies when dynamic color is unavailable', (
    tester,
  ) async {
    final store = InMemoryKeyValueStore();
    final repository = KeyValueSettingsRepository(store);
    await repository.save(
      const AppSettings(
        themeMode: AppThemeMode.system,
        dynamicColorEnabled: true,
        customColorEnabled: true,
        customColorPaletteId: 'teal',
        hapticsEnabled: true,
        animationsEnabled: true,
      ),
    );
    await pumpApp(tester, repository);

    final teal = ColorPalettes.byId('teal');
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme
          ?.colorScheme
          .primary,
      ColorScheme.fromSeed(
        seedColor: Color(teal.seedColor),
        brightness: Brightness.light,
      ).primary,
    );
    await openSettings(tester);
    expect(
      switchTile(tester, SettingsPage.dynamicColorSwitchKey).onChanged,
      isNull,
    );
    expect(
      switchTile(tester, SettingsPage.customColorSwitchKey).value,
      isTrue,
    );
    expect(find.byKey(SettingsPage.paletteListKey), findsOneWidget);
  });

  testWidgets('theme selector fills available width and scales height', (
    tester,
  ) async {
    await pumpApp(
      tester,
      KeyValueSettingsRepository(InMemoryKeyValueStore()),
      viewport: const Size(360, 800),
    );
    await openSettings(tester);

    final selector = find.byKey(SettingsPage.themeModeSelectorKey);
    final selectorSize = tester.getSize(selector);
    final selectorRect = tester.getRect(selector);
    final cardRect = tester.getRect(
      find.ancestor(of: selector, matching: find.byType(Card)).first,
    );

    expect(
      selectorSize.width,
      closeTo(cardRect.width - NexorSpacing.lg * 2, 0.01),
    );
    expect(
      selectorRect.left,
      closeTo(cardRect.left + NexorSpacing.lg, 0.01),
    );
    expect(
      selectorRect.right,
      closeTo(cardRect.right - NexorSpacing.lg, 0.01),
    );
    expect(selectorSize.height, closeTo(50, 0.5));
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme selector grows on wider devices and large text', (
    tester,
  ) async {
    await pumpApp(
      tester,
      KeyValueSettingsRepository(InMemoryKeyValueStore()),
      viewport: const Size(800, 1280),
    );
    await openSettings(tester);

    final wideSelector = find.byKey(SettingsPage.themeModeSelectorKey);
    final unscaledLabelHeight = tester.getSize(find.text('Light')).height;
    expect(tester.getSize(wideSelector).height, closeTo(60, 0.5));

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settleUi(tester);

    final scaledSize = tester.getSize(wideSelector);
    expect(scaledSize.height, greaterThanOrEqualTo(64));
    expect(
      tester.getSize(find.text('Light')).height,
      greaterThan(unscaledLabelHeight),
      reason: 'Labels should scale up with the system text setting.',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing theme mode updates MaterialApp and persists', (
    tester,
  ) async {
    final store = InMemoryKeyValueStore();
    final repository = KeyValueSettingsRepository(store);
    await pumpApp(tester, repository);
    await openSettings(tester);

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );

    await tester.tap(find.text('Dark'));
    await settleUi(tester);

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect((await repository.load()).themeMode, AppThemeMode.dark);

    await tester.tap(find.text('Light'));
    await settleUi(tester);

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    expect((await repository.load()).themeMode, AppThemeMode.light);

    await tester.tap(find.text('System'));
    await settleUi(tester);

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    expect((await repository.load()).themeMode, AppThemeMode.system);
  });

  testWidgets('toggling haptics and animations persists each change', (
    tester,
  ) async {
    final store = InMemoryKeyValueStore();
    final repository = KeyValueSettingsRepository(store);
    await pumpApp(tester, repository);
    await openSettings(tester);

    await tester.tap(find.byKey(SettingsPage.hapticsSwitchKey));
    await settleUi(tester);
    expect(switchTile(tester, SettingsPage.hapticsSwitchKey).value, isFalse);
    expect((await repository.load()).hapticsEnabled, isFalse);

    await tester.tap(find.byKey(SettingsPage.animationsSwitchKey));
    await settleUi(tester);
    expect(switchTile(tester, SettingsPage.animationsSwitchKey).value, isFalse);
    expect((await repository.load()).animationsEnabled, isFalse);

    await tester.tap(find.byKey(SettingsPage.hapticsSwitchKey));
    await settleUi(tester);
    expect(switchTile(tester, SettingsPage.hapticsSwitchKey).value, isTrue);
    expect((await repository.load()).hapticsEnabled, isTrue);
  });

  testWidgets('damaged settings show an explicit error and reset recovers', (
    tester,
  ) async {
    final store = InMemoryKeyValueStore();
    await store.write(KeyValueSettingsRepository.defaultStorageKey, '{');
    final repository = KeyValueSettingsRepository(store);
    await pumpApp(tester, repository);
    await openSettings(tester);

    expect(find.text("Couldn't load settings"), findsOneWidget);
    expect(find.textContaining('appear to be damaged'), findsOneWidget);
    expect(find.byKey(SettingsPage.retryButtonKey), findsOneWidget);
    expect(find.byKey(SettingsPage.resetButtonKey), findsOneWidget);
    expect(find.text('Appearance'), findsNothing);

    await tester.tap(find.byKey(SettingsPage.resetButtonKey));
    await settleUi(tester);

    expect(find.text("Couldn't load settings"), findsNothing);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    expect(await repository.load(), const AppSettings.defaults());
  });

  testWidgets(
      'unsupported schema shows newer-version guidance and retry '
      'preserves stored data', (tester) async {
    final store = InMemoryKeyValueStore();
    const rawFuture = '{"schemaVersion":2,"themeMode":"dark"}';
    await store.write(KeyValueSettingsRepository.defaultStorageKey, rawFuture);
    await pumpApp(tester, KeyValueSettingsRepository(store));
    await openSettings(tester);

    expect(find.text("Couldn't load settings"), findsOneWidget);
    expect(find.textContaining('newer version of NEXOR'), findsOneWidget);

    await tester.tap(find.byKey(SettingsPage.retryButtonKey));
    await settleUi(tester);

    expect(find.text("Couldn't load settings"), findsOneWidget);
    expect(
      await store.read(KeyValueSettingsRepository.defaultStorageKey),
      rawFuture,
    );
  });

  testWidgets('save failure shows an error banner and reverts the toggle', (
    tester,
  ) async {
    await pumpApp(tester, _FailingSaveRepository());
    await openSettings(tester);

    expect(switchTile(tester, SettingsPage.hapticsSwitchKey).value, isTrue);

    await tester.tap(find.byKey(SettingsPage.hapticsSwitchKey));
    await settleUi(tester);

    expect(
      find.text("Couldn't save settings. Your last change was reverted."),
      findsOneWidget,
    );
    expect(switchTile(tester, SettingsPage.hapticsSwitchKey).value, isTrue);
    expect(
      switchTile(tester, SettingsPage.hapticsSwitchKey).onChanged,
      isNotNull,
    );
  });

  testWidgets('shows a loading state until initial load completes', (
    tester,
  ) async {
    final repository = _PendingLoadRepository();
    useCompactViewport(tester);
    await tester.pumpWidget(
      NexorApp(
        settingsRepository: repository,
        aiConfigurationRepository: KeyValueAiConfigurationRepository(
          InMemoryKeyValueStore(),
        ),
        secretStore: InMemorySecretStore(),
        aiProviderGateway: const HttpAiProviderGateway(),
        documentRepository: FileStoreDocumentRepository(
          InMemoryFileStore(),
        ),
        documentNoteRepository: FileStoreDocumentNoteRepository(
          InMemoryFileStore(),
        ),
        documentHighlightRepository: FileStoreDocumentHighlightRepository(
          InMemoryFileStore(),
        ),
        translationHistoryRepository: KeyValueTranslationHistoryRepository(
          InMemoryKeyValueStore(),
        ),
        customTranslationPromptRepository:
            KeyValueCustomTranslationPromptRepository(
          InMemoryKeyValueStore(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Loading settings…'), findsOneWidget);
    expect(find.text('Appearance'), findsNothing);

    repository.loadCompleter.complete(const AppSettings.defaults());
    await settleUi(tester);

    expect(find.text('Loading settings…'), findsNothing);
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('edits the translator input limit and persists it',
      (tester) async {
    final store = InMemoryKeyValueStore();
    final repository = KeyValueSettingsRepository(store);
    await pumpApp(tester, repository);
    await openSettings(tester);

    final tile = find.byKey(SettingsPage.translatorLimitTileKey);
    await tester.scrollUntilVisible(
      tile,
      300,
      scrollable: find.descendant(
        of: find.byType(SettingsPage),
        matching: find.byType(Scrollable),
      ),
    );
    await settleUi(tester);
    expect(find.text('6,000'), findsOneWidget);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(SettingsPage.translatorLimitFieldKey),
      '2500',
    );
    await tester.tap(find.byKey(SettingsPage.translatorLimitSaveKey));
    await tester.pumpAndSettle();

    expect((await repository.load()).translatorInputLimit, 2500);
    expect(find.text('2,500'), findsOneWidget);
  });

  testWidgets('settings screen includes the AI configuration section', (
    tester,
  ) async {
    await pumpApp(tester, KeyValueSettingsRepository(InMemoryKeyValueStore()));
    await openSettings(tester);

    await tester.scrollUntilVisible(
      find.text('No AI providers configured yet.'),
      300,
      scrollable: find.descendant(
        of: find.byType(SettingsPage),
        matching: find.byType(Scrollable),
      ),
    );
    await settleUi(tester);

    expect(find.text('Providers'), findsOneWidget);
    expect(find.text('Model usage'), findsOneWidget);
    expect(find.text('Global default model'), findsOneWidget);
    expect(find.text('Not set'), findsOneWidget);
  });
}
