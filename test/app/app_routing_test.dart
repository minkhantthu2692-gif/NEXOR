import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/app/routing/app_routes.dart';
import 'package:universal_document_studio/app/shell/app_shell.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_secret_store.dart';
import 'package:universal_document_studio/features/ai/data/http_ai_provider_gateway.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_highlight_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_note_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_repository.dart';
import 'package:universal_document_studio/features/documents/domain/document.dart';
import 'package:universal_document_studio/features/documents/domain/document_block.dart';
import 'package:universal_document_studio/features/documents/domain/document_metadata.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';
import 'package:universal_document_studio/features/documents/domain/document_section.dart';
import 'package:universal_document_studio/features/documents/domain/text_run.dart';
import 'package:universal_document_studio/features/documents/presentation/document_library_page.dart';
import 'package:universal_document_studio/features/documents/presentation/document_viewer_page.dart';
import 'package:universal_document_studio/features/scanner/presentation/scanner_page.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_custom_translation_prompt_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_translation_history_repository.dart';

final _createdAt = DateTime.utc(2026, 12, 25, 9);
final _updatedAt = DateTime.utc(2026, 12, 25, 10);

Document _document(String id, {required String title}) {
  return Document(
    id: id,
    metadata: DocumentMetadata(
      title: title,
      createdAt: _createdAt,
      updatedAt: _updatedAt,
    ),
    provenance: DocumentProvenance(
      source: DocumentSourceType.created,
    ),
    sections: [
      DocumentSection(
        id: 'section-1',
        blocks: [
          ParagraphBlock(
            id: 'block-1',
            runs: [TextRun(text: 'Body of $title')],
          ),
        ],
      ),
    ],
  );
}

Future<FileStoreDocumentRepository> _repositoryWith(
  Document document,
) async {
  final repository = FileStoreDocumentRepository(InMemoryFileStore());
  await repository.create(document);
  return repository;
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required FileStoreDocumentRepository documentRepository,
  String? initialLocation,
}) async {
  await tester.pumpWidget(
    NexorApp(
      settingsRepository: KeyValueSettingsRepository(InMemoryKeyValueStore()),
      aiConfigurationRepository: KeyValueAiConfigurationRepository(
        InMemoryKeyValueStore(),
      ),
      secretStore: InMemorySecretStore(),
      aiProviderGateway: const HttpAiProviderGateway(),
      documentRepository: documentRepository,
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
      initialLocation: initialLocation,
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _setCompactSurface(WidgetTester tester) async {
  tester.view.physicalSize = const Size(480, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('AppRoutes', () {
    test('builds canonical document locations with encoded IDs', () {
      expect(AppRoutes.document('doc-1'), '/home/documents/doc-1');
      expect(
        AppRoutes.document('doc/with space?'),
        '/home/documents/doc%2Fwith%20space%3F',
      );
    });

    test('normalizes in-app aliases and custom-scheme deep links', () {
      expect(AppRoutes.normalize(Uri.parse('/')), AppRoutes.home);
      expect(AppRoutes.normalize(Uri.parse('/home')), isNull);
      expect(
        AppRoutes.normalize(Uri.parse('/documents/doc-1')),
        '/home/documents/doc-1',
      );
      expect(
        AppRoutes.normalize(Uri.parse('nexor://documents/doc-1')),
        '/home/documents/doc-1',
      );
      expect(
        AppRoutes.normalize(Uri.parse('nexor://documents/doc%2Fwith%20space')),
        '/home/documents/doc%2Fwith%20space',
      );
      expect(
        AppRoutes.normalize(Uri.parse('nexor://home')),
        AppRoutes.home,
      );
      expect(
        AppRoutes.normalize(Uri.parse('nexor://translator')),
        AppRoutes.translator,
      );
      expect(
        AppRoutes.normalize(Uri.parse('/translator')),
        isNull,
      );
      expect(
        AppRoutes.normalize(Uri.parse('nexor://projects')),
        AppRoutes.projects,
      );
      expect(
        AppRoutes.normalize(Uri.parse('nexor:///scanner')),
        AppRoutes.scanner,
      );
      expect(
        AppRoutes.normalize(Uri.parse('nexor://settings')),
        AppRoutes.settings,
      );
      expect(
        AppRoutes.normalize(Uri.parse('nexor://documents')),
        AppRoutes.home,
      );
      expect(
        AppRoutes.normalize(Uri.parse('/home/documents/doc-1')),
        isNull,
      );
      expect(AppRoutes.normalize(Uri.parse('nexor://unknown')), isNull);
      expect(AppRoutes.normalize(Uri.parse('/not-a-route')), isNull);
    });
  });

  group('NexorApp routing', () {
    testWidgets('opens a deep-linked document over Home and returns on back', (
      tester,
    ) async {
      const id = 'doc/with space?#';
      final repository = await _repositoryWith(
        _document(id, title: 'Deep Linked Notes'),
      );

      await _pumpApp(
        tester,
        documentRepository: repository,
        initialLocation: 'nexor://documents/${Uri.encodeComponent(id)}',
      );

      expect(find.byType(DocumentViewerPage), findsOneWidget);
      expect(find.text('Deep Linked Notes'), findsOneWidget);
      expect(find.text('Body of Deep Linked Notes'), findsOneWidget);
      expect(find.text('Document library'), findsNothing);

      await tester.tap(find.byType(BackButton));
      await _settle(tester);

      expect(find.byType(DocumentViewerPage), findsNothing);
      expect(find.byType(DocumentLibraryPage), findsOneWidget);
      expect(find.text('Deep Linked Notes'), findsOneWidget);
      expect(find.text('Document library'), findsOneWidget);
    });

    testWidgets('opens a deep-linked destination in the shell', (tester) async {
      await _setCompactSurface(tester);
      final repository = FileStoreDocumentRepository(InMemoryFileStore());

      await _pumpApp(
        tester,
        documentRepository: repository,
        initialLocation: 'nexor://settings',
      );

      expect(find.byType(AppShell), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        AppDestination.settings.index,
      );
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
    });

    testWidgets('opens the Scanner page from a deep link', (tester) async {
      await _setCompactSurface(tester);
      final repository = FileStoreDocumentRepository(InMemoryFileStore());

      await _pumpApp(
        tester,
        documentRepository: repository,
        initialLocation: 'nexor://scanner',
      );

      expect(find.byType(AppShell), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        AppDestination.scanner.index,
      );
      expect(find.byType(ScannerPage), findsOneWidget);
      expect(find.text('Document scan'), findsOneWidget);
      expect(find.text('QR code scan'), findsOneWidget);
      expect(find.byKey(ScannerPage.unavailableKey), findsOneWidget);
    });

    testWidgets('opens a deep-linked Translator page outside the shell', (
      tester,
    ) async {
      await _setCompactSurface(tester);
      final repository = FileStoreDocumentRepository(InMemoryFileStore());

      await _pumpApp(
        tester,
        documentRepository: repository,
        initialLocation: 'nexor://translator',
      );

      expect(find.text('Text to translate'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byTooltip('Go to Home'));
      await _settle(tester);

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('No documents yet'), findsOneWidget);
      expect(find.byType(DocumentLibraryPage), findsOneWidget);
    });

    testWidgets('shows the viewer error for a missing deep-linked document', (
      tester,
    ) async {
      final repository = FileStoreDocumentRepository(InMemoryFileStore());

      await _pumpApp(
        tester,
        documentRepository: repository,
        initialLocation: 'nexor://documents/missing-doc',
      );

      expect(find.byType(DocumentViewerPage), findsOneWidget);
      expect(find.byKey(DocumentViewerPage.errorViewKey), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await _settle(tester);

      expect(find.byType(DocumentViewerPage), findsNothing);
      expect(find.byType(DocumentLibraryPage), findsOneWidget);
    });

    testWidgets('shows a recoverable page for an unknown route', (
      tester,
    ) async {
      final repository = FileStoreDocumentRepository(InMemoryFileStore());

      await _pumpApp(
        tester,
        documentRepository: repository,
        initialLocation: '/not-a-route',
      );

      expect(
        find.byKey(const ValueKey<String>('app-route-error')),
        findsOneWidget,
      );
      expect(find.text('Page not found'), findsOneWidget);
      expect(
        find.text("This link doesn't match a NEXOR screen."),
        findsOneWidget,
      );

      await tester.tap(find.text('Go to Home'));
      await _settle(tester);

      expect(find.byType(DocumentLibraryPage), findsOneWidget);
      expect(find.text('No documents yet'), findsOneWidget);
    });

    testWidgets('handles warm deep links through the active router', (
      tester,
    ) async {
      await _setCompactSurface(tester);
      final repository = await _repositoryWith(
        _document('doc-1', title: 'Warm Link'),
      );

      await _pumpApp(tester, documentRepository: repository);

      final router = GoRouter.of(tester.element(find.byType(AppShell)));
      router.go('nexor://documents/doc-1');
      await _settle(tester);

      expect(find.byType(DocumentViewerPage), findsOneWidget);
      expect(find.text('Warm Link'), findsOneWidget);

      router.go('nexor://projects');
      await _settle(tester);

      expect(find.byType(DocumentViewerPage), findsNothing);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        AppDestination.projects.index,
      );
      expect(
        find.textContaining('Projects will appear here'),
        findsOneWidget,
      );
    });

    testWidgets('uses routed locations when opening a document from Home', (
      tester,
    ) async {
      final repository = await _repositoryWith(
        _document('doc-1', title: 'Routed Notes'),
      );

      await _pumpApp(tester, documentRepository: repository);

      await tester.tap(
        find.byKey(const ValueKey<String>('document-card-doc-1')),
      );
      await _settle(tester);

      expect(find.byType(DocumentViewerPage), findsOneWidget);
      final viewerContext = tester.element(find.byType(DocumentViewerPage));
      expect(
        GoRouterState.of(viewerContext).uri.path,
        '/home/documents/doc-1',
      );

      await tester.tap(find.byType(BackButton));
      await _settle(tester);

      expect(find.byType(DocumentViewerPage), findsNothing);
      expect(
        GoRouterState.of(
          tester.element(find.byType(DocumentLibraryPage)),
        ).uri.path,
        AppRoutes.home,
      );
    });
  });
}
