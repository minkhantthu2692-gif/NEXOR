import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/design_system/design_system.dart';
import 'package:universal_document_studio/features/documents/application/document_library_controller.dart';
import 'package:universal_document_studio/features/documents/domain/document.dart';
import 'package:universal_document_studio/features/documents/domain/document_block.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_metadata.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';
import 'package:universal_document_studio/features/documents/domain/document_repository.dart';
import 'package:universal_document_studio/features/documents/domain/document_section.dart';
import 'package:universal_document_studio/features/documents/domain/text_run.dart';
import 'package:universal_document_studio/features/documents/presentation/document_library_page.dart';

final _createdAt = DateTime.utc(2026, 12, 24, 10, 30);
final _importedAt = DateTime.utc(2026, 12, 24, 10, 29, 30);
final _updatedAt = DateTime.utc(2026, 12, 24, 11, 45);

final class _FakeDocumentRepository implements DocumentRepository {
  _FakeDocumentRepository({List<Document> documents = const <Document>[]})
      : documents = List<Document>.of(documents);

  final List<Document> documents;
  Completer<List<Document>>? pendingList;
  Object? listError;
  int listCalls = 0;

  @override
  Future<List<Document>> list() async {
    listCalls++;
    final pending = pendingList;
    if (pending != null) {
      return pending.future;
    }
    final error = listError;
    if (error != null) {
      throw error;
    }
    return List<Document>.of(documents);
  }

  @override
  Future<void> create(Document document) async {
    throw UnimplementedError();
  }

  @override
  Future<Document> read(String id) async {
    throw UnimplementedError();
  }

  @override
  Future<void> update(Document document) async {
    throw UnimplementedError();
  }

  @override
  Future<void> delete(String id) async {
    throw UnimplementedError();
  }
}

Document _document(
  String id, {
  required String title,
  List<String> authors = const <String>[],
  DocumentSourceType source = DocumentSourceType.imported,
  DateTime? updatedAt,
}) {
  final isCreated = source == DocumentSourceType.created;
  return Document(
    id: id,
    metadata: DocumentMetadata(
      title: title,
      authors: authors,
      createdAt: _createdAt,
      updatedAt: updatedAt ?? _updatedAt,
    ),
    provenance: DocumentProvenance(
      source: source,
      sourceFileName: isCreated ? null : 'source-$id.pdf',
      importedAt: isCreated ? null : _importedAt,
    ),
    sections: <DocumentSection>[
      DocumentSection(
        id: 'section-$id',
        blocks: <DocumentBlock>[
          ParagraphBlock(
            id: 'block-$id',
            runs: <TextRun>[TextRun(text: 'Body of $id')],
          ),
        ],
      ),
    ],
  );
}

String _updatedLabel([DateTime? updatedAt]) {
  const localizations = DefaultMaterialLocalizations();
  return localizations.formatShortDate((updatedAt ?? _updatedAt).toLocal());
}

Future<void> _pumpLibrary(
  WidgetTester tester,
  DocumentLibraryController controller,
) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: NexorTheme.light(),
      home: Scaffold(
        body: DocumentLibraryPage(controller: controller),
      ),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('shows a loading state until the initial load completes', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository()
      ..pendingList = Completer<List<Document>>();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await tester.pump();

    expect(find.byKey(DocumentLibraryPage.loadingViewKey), findsOneWidget);
    expect(find.text('Loading documents…'), findsOneWidget);
    expect(find.byKey(DocumentLibraryPage.emptyViewKey), findsNothing);

    repository.pendingList!.complete(<Document>[]);
    await _settle(tester);

    expect(find.byKey(DocumentLibraryPage.loadingViewKey), findsNothing);
    expect(find.byKey(DocumentLibraryPage.emptyViewKey), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
  });

  testWidgets('shows an empty state when no documents are stored', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);

    expect(find.byKey(DocumentLibraryPage.emptyViewKey), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
    expect(
      find.text('Documents saved on this device will appear here.'),
      findsOneWidget,
    );
    expect(find.byKey(DocumentLibraryPage.listKey), findsNothing);
    expect(find.byKey(DocumentLibraryPage.retryButtonKey), findsNothing);
  });

  testWidgets('lists documents in library order with title and metadata', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-b',
          title: 'Beta Notes',
          authors: const <String>['Ada Lovelace', 'Grace Hopper'],
        ),
        _document('doc-a', title: 'Alpha Draft'),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);

    expect(find.byKey(DocumentLibraryPage.listKey), findsOneWidget);
    expect(find.text('Document library'), findsOneWidget);
    expect(find.text('2 documents'), findsOneWidget);
    expect(find.text('Alpha Draft'), findsOneWidget);
    expect(find.text('Beta Notes'), findsOneWidget);
    expect(find.text('Ada Lovelace, Grace Hopper'), findsOneWidget);
    expect(
      find.text('Imported · Updated ${_updatedLabel()}'),
      findsNWidgets(2),
    );
    expect(
      tester.getTopLeft(find.text('Alpha Draft')).dy,
      lessThan(tester.getTopLeft(find.text('Beta Notes')).dy),
    );
  });

  testWidgets('labels each document provenance in the list', (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-1',
          title: 'Created Doc',
          source: DocumentSourceType.created,
        ),
        _document(
          'doc-2',
          title: 'Imported Doc',
          source: DocumentSourceType.imported,
        ),
        _document(
          'doc-3',
          title: 'Scanned Doc',
          source: DocumentSourceType.scanned,
        ),
        _document(
          'doc-4',
          title: 'Derived Doc',
          source: DocumentSourceType.derived,
        ),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);

    final updated = _updatedLabel();
    expect(find.text('Created · Updated $updated'), findsOneWidget);
    expect(find.text('Imported · Updated $updated'), findsOneWidget);
    expect(find.text('Scanned · Updated $updated'), findsOneWidget);
    expect(find.text('Derived · Updated $updated'), findsOneWidget);
    expect(find.byIcon(Icons.description_outlined), findsOneWidget);
    expect(find.byIcon(Icons.upload_file_outlined), findsOneWidget);
    expect(find.byIcon(Icons.document_scanner_outlined), findsOneWidget);
    expect(find.byIcon(Icons.account_tree_outlined), findsOneWidget);
    expect(find.text('4 documents'), findsOneWidget);
  });

  testWidgets('shows a typed load error and retry recovers the library', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Recovered Notes'),
      ],
    )..listError = const DocumentStorageException('list');
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);

    expect(find.byKey(DocumentLibraryPage.errorViewKey), findsOneWidget);
    expect(find.text("Couldn't load documents"), findsOneWidget);
    expect(
      find.textContaining('could not be read from local storage'),
      findsOneWidget,
    );
    expect(find.byKey(DocumentLibraryPage.retryButtonKey), findsOneWidget);
    expect(find.text('Recovered Notes'), findsNothing);

    repository.listError = null;
    await tester.tap(find.byKey(DocumentLibraryPage.retryButtonKey));
    await _settle(tester);

    expect(find.byKey(DocumentLibraryPage.errorViewKey), findsNothing);
    expect(find.text('Recovered Notes'), findsOneWidget);
    expect(repository.listCalls, 2);
  });

  testWidgets('explains when a document was saved by a newer version', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository()
      ..listError = const UnsupportedDocumentSchemaException(
        foundVersion: 2,
        supportedVersion: 1,
      );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);

    expect(find.text("Couldn't load documents"), findsOneWidget);
    expect(
      find.textContaining('saved by a newer version of NEXOR'),
      findsOneWidget,
    );
    expect(find.byKey(DocumentLibraryPage.retryButtonKey), findsOneWidget);
  });

  testWidgets(
      'failed refresh keeps the last loaded library with an error '
      'banner', (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Alpha Draft'),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    expect(find.text('Alpha Draft'), findsOneWidget);

    repository.listError = const DocumentOperationException('offline');
    unawaited(controller.refresh());
    await _settle(tester);

    expect(find.byKey(DocumentLibraryPage.staleBannerKey), findsOneWidget);
    expect(find.text("Couldn't refresh documents"), findsOneWidget);
    expect(
      find.textContaining('Showing the last loaded library'),
      findsOneWidget,
    );
    expect(find.text('Alpha Draft'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
    expect(find.byKey(DocumentLibraryPage.retryButtonKey), findsOneWidget);

    repository
      ..listError = null
      ..documents.add(_document('doc-b', title: 'Beta Notes'));
    await tester.tap(find.byKey(DocumentLibraryPage.retryButtonKey));
    await _settle(tester);

    expect(find.byKey(DocumentLibraryPage.staleBannerKey), findsNothing);
    expect(find.text('Alpha Draft'), findsOneWidget);
    expect(find.text('Beta Notes'), findsOneWidget);
    expect(find.text('2 documents'), findsOneWidget);
    expect(repository.listCalls, 3);
  });

  testWidgets('follows a replacement controller when the widget updates', (
    tester,
  ) async {
    final firstRepository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'First Library'),
      ],
    );
    final first = DocumentLibraryController(firstRepository);
    final secondRepository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-b', title: 'Second Library'),
      ],
    );
    final second = DocumentLibraryController(secondRepository);
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    unawaited(first.load());
    await _pumpLibrary(tester, first);
    await _settle(tester);
    expect(find.text('First Library'), findsOneWidget);

    unawaited(second.load());
    await _pumpLibrary(tester, second);
    await _settle(tester);
    expect(find.text('Second Library'), findsOneWidget);
    expect(find.text('First Library'), findsNothing);

    firstRepository.documents.add(
      _document('doc-c', title: 'Stale Library'),
    );
    await first.refresh();
    await _settle(tester);
    expect(find.text('Stale Library'), findsNothing);
  });
}
