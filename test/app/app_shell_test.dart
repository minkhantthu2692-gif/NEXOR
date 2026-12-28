import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/app/shell/app_shell.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_secret_store.dart';
import 'package:universal_document_studio/design_system/design_system.dart';
import 'package:universal_document_studio/features/ai/data/http_ai_provider_gateway.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_highlight_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_note_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_repository.dart';
import 'package:universal_document_studio/features/documents/presentation/document_library_page.dart';
import 'package:universal_document_studio/features/scanner/presentation/scanner_page.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/translator/presentation/translator_page.dart';
import 'package:universal_document_studio/features/translator/data/key_value_custom_translation_prompt_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_translation_history_repository.dart';

void main() {
  Future<void> pumpShell(WidgetTester tester) async {
    await tester.pumpWidget(
      NexorApp(
        settingsRepository: KeyValueSettingsRepository(
          InMemoryKeyValueStore(),
        ),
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
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> setSurfaceSize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('app shell starts on the document library home', (tester) async {
    await setSurfaceSize(tester, const Size(480, 800));
    await pumpShell(tester);

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(find.byType(AppShell), findsOneWidget);
    expect(navigationBar.selectedIndex, AppDestination.home.index);
    expect(navigationBar.destinations, hasLength(AppDestination.values.length));
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Translator'),
      ),
      findsNothing,
    );
    expect(find.byKey(DocumentLibraryPage.translatorButtonKey), findsOneWidget);
    expect(find.text('NEXOR'), findsOneWidget);
    expect(find.byTooltip('Refresh documents'), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
  });

  testWidgets('selecting destinations updates the shell content', (
    tester,
  ) async {
    await setSurfaceSize(tester, const Size(480, 800));
    await pumpShell(tester);

    await tester.tap(find.text('Projects'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      AppDestination.projects.index,
    );
    expect(
      find.textContaining('Projects will appear here'),
      findsOneWidget,
    );
    expect(find.byTooltip('Refresh documents'), findsNothing);

    await tester.tap(find.text('Scanner'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ScannerPage), findsOneWidget);
    expect(find.text('Document scan'), findsOneWidget);
    expect(find.text('QR code scan'), findsOneWidget);
    expect(find.byKey(ScannerPage.unavailableKey), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Haptic feedback'), findsOneWidget);
    expect(find.byTooltip('Refresh documents'), findsNothing);

    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.byTooltip('Refresh documents'), findsOneWidget);
  });

  testWidgets('opens Translator from the Home quick action outside the shell', (
    tester,
  ) async {
    await setSurfaceSize(tester, const Size(480, 800));
    await pumpShell(tester);

    await tester.tap(find.byKey(DocumentLibraryPage.translatorButtonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(TranslatorPage), findsOneWidget);
    expect(find.text('Text to translate'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(TranslatorPage), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
  });

  testWidgets('compact widths use bottom NavigationBar only', (tester) async {
    await setSurfaceSize(tester, const Size(480, 800));
    await pumpShell(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('expanded widths use NavigationRail only', (tester) async {
    await setSurfaceSize(tester, const Size(1000, 800));
    await pumpShell(tester);

    final navigationRail = tester.widget<NavigationRail>(
      find.byType(NavigationRail),
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(VerticalDivider), findsOneWidget);
    expect(navigationRail.selectedIndex, AppDestination.home.index);
    expect(
      navigationRail.destinations,
      hasLength(AppDestination.values.length),
    );
    expect(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Translator'),
      ),
      findsNothing,
    );
    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.byTooltip('Refresh documents'), findsOneWidget);
  });

  testWidgets('NavigationRail switches destinations on expanded widths', (
    tester,
  ) async {
    await setSurfaceSize(tester, const Size(1000, 800));
    await pumpShell(tester);

    final rail = find.byType(NavigationRail);

    await tester.tap(
      find.descendant(of: rail, matching: find.text('Scanner')).first,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex,
      AppDestination.scanner.index,
    );
    expect(find.byType(ScannerPage), findsOneWidget);
    expect(find.text('Document scan'), findsOneWidget);
    expect(find.text('QR code scan'), findsOneWidget);
    expect(find.byKey(ScannerPage.unavailableKey), findsOneWidget);
    expect(find.byTooltip('Refresh documents'), findsNothing);

    await tester.tap(
      find.descendant(of: rail, matching: find.text('Home')).first,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.byTooltip('Refresh documents'), findsOneWidget);
  });

  test('breakpoint classifies compact widths below 600', () {
    expect(NexorBreakpoints.isCompact(599), isTrue);
    expect(NexorBreakpoints.isCompact(600), isFalse);
    expect(NexorBreakpoints.isCompact(1000), isFalse);
  });
}
