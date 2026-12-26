import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_highlight_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_note_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_repository.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/settings/domain/app_settings.dart';
import 'package:universal_document_studio/features/settings/domain/settings_exceptions.dart';
import 'package:universal_document_studio/features/settings/domain/settings_repository.dart';
import 'package:universal_document_studio/features/settings/presentation/settings_page.dart';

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
    hapticsEnabled: false,
    animationsEnabled: false,
  );

  void useCompactViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(480, 800);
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
    SettingsRepository repository,
  ) async {
    useCompactViewport(tester);
    await tester.pumpWidget(
      NexorApp(
        settingsRepository: repository,
        documentRepository: FileStoreDocumentRepository(
          InMemoryFileStore(),
        ),
        documentNoteRepository: FileStoreDocumentNoteRepository(
          InMemoryFileStore(),
        ),
        documentHighlightRepository: FileStoreDocumentHighlightRepository(
          InMemoryFileStore(),
        ),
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
      'color', (tester) async {
    final store = InMemoryKeyValueStore();
    await KeyValueSettingsRepository(store).save(
      const AppSettings(
        themeMode: AppThemeMode.light,
        dynamicColorEnabled: false,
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
    expect(find.textContaining('Not yet available'), findsOneWidget);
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
        documentRepository: FileStoreDocumentRepository(
          InMemoryFileStore(),
        ),
        documentNoteRepository: FileStoreDocumentNoteRepository(
          InMemoryFileStore(),
        ),
        documentHighlightRepository: FileStoreDocumentHighlightRepository(
          InMemoryFileStore(),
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
}
