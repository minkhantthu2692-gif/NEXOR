import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/core/storage/storage.dart';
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
import 'package:universal_document_studio/features/documents/presentation/delete_document_dialog.dart';
import 'package:universal_document_studio/features/documents/presentation/document_library_page.dart';
import 'package:universal_document_studio/features/documents/presentation/document_note_dialog.dart';
import 'package:universal_document_studio/features/documents/presentation/document_viewer_page.dart';
import 'package:universal_document_studio/features/documents/presentation/new_document_dialog.dart';
import 'package:universal_document_studio/features/documents/presentation/rename_document_dialog.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_custom_translation_prompt_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_translation_history_repository.dart';

final _createdAt = DateTime.utc(2026, 12, 24, 10, 30);
final _importedAt = DateTime.utc(2026, 12, 24, 10, 29, 30);
final _updatedAt = DateTime.utc(2026, 12, 24, 11, 45);

Document _document(
  String id, {
  required String title,
  List<String> authors = const <String>[],
  DocumentSourceType source = DocumentSourceType.imported,
}) {
  final isCreated = source == DocumentSourceType.created;
  return Document(
    id: id,
    metadata: DocumentMetadata(
      title: title,
      authors: authors,
      createdAt: _createdAt,
      updatedAt: _updatedAt,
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

StoragePath _documentPathForId(String id) {
  final hex = utf8
      .encode(id)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return StoragePath.parse('documents/doc-$hex.json');
}

Future<void> _pumpApp(
  WidgetTester tester,
  FileStoreDocumentRepository documentRepository, {
  FileStoreDocumentNoteRepository? documentNoteRepository,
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
      documentNoteRepository: documentNoteRepository ??
          FileStoreDocumentNoteRepository(InMemoryFileStore()),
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
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('loads persisted local documents on the Home destination', (
    tester,
  ) async {
    final store = InMemoryFileStore();
    final repository = FileStoreDocumentRepository(store);
    await repository.create(
      _document(
        'doc-1',
        title: 'Field Notes',
        authors: const <String>['Ada Lovelace'],
      ),
    );
    await repository.create(
      _document(
        'doc-2',
        title: 'Meeting Minutes',
        source: DocumentSourceType.created,
      ),
    );

    await _pumpApp(tester, repository);

    expect(find.text('NEXOR'), findsOneWidget);
    expect(find.byTooltip('Refresh documents'), findsOneWidget);
    expect(find.text('Document library'), findsOneWidget);
    expect(find.text('2 documents'), findsOneWidget);
    expect(find.text('Field Notes'), findsOneWidget);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('Meeting Minutes'), findsOneWidget);
    expect(find.textContaining('Imported · Updated'), findsOneWidget);
    expect(find.textContaining('Created · Updated'), findsOneWidget);
    expect(find.text('No documents yet'), findsNothing);
  });

  testWidgets('opens a read-only document viewer from the Home library', (
    tester,
  ) async {
    final store = InMemoryFileStore();
    final repository = FileStoreDocumentRepository(store);
    await repository.create(
      _document(
        'doc-1',
        title: 'Field Notes',
        authors: const <String>['Ada Lovelace'],
      ),
    );
    await _pumpApp(tester, repository);

    await tester.tap(
      find.byKey(const ValueKey<String>('document-card-doc-1')),
    );
    await _settle(tester);

    expect(find.byType(DocumentViewerPage), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.titleKey), findsOneWidget);
    expect(find.text('Field Notes'), findsOneWidget);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('Body of doc-1'), findsOneWidget);
    expect(find.textContaining('Imported · Updated'), findsOneWidget);
    expect(find.text('Document library'), findsNothing);

    await tester.tap(find.byType(BackButton));
    await _settle(tester);

    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.text('Document library'), findsOneWidget);
    expect(find.text('Field Notes'), findsOneWidget);
  });

  testWidgets('renames a document from the viewer and persists the new title', (
    tester,
  ) async {
    final store = InMemoryFileStore();
    final repository = FileStoreDocumentRepository(store);
    final original = _document(
      'doc-1',
      title: 'Field Notes',
      authors: const <String>['Ada Lovelace'],
    );
    await repository.create(original);
    await _pumpApp(tester, repository);

    await tester.tap(
      find.byKey(const ValueKey<String>('document-card-doc-1')),
    );
    await _settle(tester);
    await tester.tap(find.byKey(DocumentViewerPage.renameButtonKey));
    await tester.pumpAndSettle();

    final titleField = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(RenameDocumentDialog.titleFieldKey),
        matching: find.byType(EditableText),
      ),
    );
    expect(titleField.controller.text, 'Field Notes');

    await tester.enterText(
      find.byKey(RenameDocumentDialog.titleFieldKey),
      '  Archived Notes  ',
    );
    await tester.tap(find.byKey(RenameDocumentDialog.renameButtonKey));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Archived Notes',
    );
    expect(find.text('Renamed to "Archived Notes"'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await _settle(tester);

    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.text('Archived Notes'), findsOneWidget);
    expect(find.text('Field Notes'), findsNothing);

    final persisted = await FileStoreDocumentRepository(store).list();
    expect(persisted, hasLength(1));
    final renamed = persisted.single;
    expect(renamed.id, original.id);
    expect(renamed.metadata.title, 'Archived Notes');
    expect(renamed.metadata.authors, original.metadata.authors);
    expect(renamed.metadata.createdAt, original.metadata.createdAt);
    expect(renamed.metadata.updatedAt.isUtc, isTrue);
    expect(
      renamed.metadata.updatedAt.isBefore(original.metadata.updatedAt),
      isFalse,
    );
    expect(renamed.provenance, original.provenance);
    expect(
      renamed.sections.single.blocks.single,
      original.sections.single.blocks.single,
    );
  });

  testWidgets('deletes a document from the viewer and persists the removal', (
    tester,
  ) async {
    final store = InMemoryFileStore();
    final repository = FileStoreDocumentRepository(store);
    await repository.create(_document('doc-1', title: 'Field Notes'));
    await repository.create(_document('doc-2', title: 'Keep Me'));
    await _pumpApp(tester, repository);

    await tester.tap(
      find.byKey(const ValueKey<String>('document-card-doc-1')),
    );
    await _settle(tester);
    expect(find.text('Field Notes'), findsOneWidget);

    await tester.tap(find.byKey(DocumentViewerPage.deleteButtonKey));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteDocumentDialog), findsOneWidget);
    expect(
      find.text(
        'Delete "Field Notes" from this device? This can\'t be undone.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(DeleteDocumentDialog.deleteButtonKey));
    await tester.pumpAndSettle();

    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.byKey(DocumentLibraryPage.listKey), findsOneWidget);
    expect(find.text('Keep Me'), findsOneWidget);
    expect(find.text('Field Notes'), findsNothing);
    expect(find.text('1 document'), findsOneWidget);
    expect(find.text('Deleted "Field Notes"'), findsOneWidget);
    expect(await store.exists(_documentPathForId('doc-1')), isFalse);
    expect(await store.exists(_documentPathForId('doc-2')), isTrue);

    final persisted = await FileStoreDocumentRepository(store).list();
    expect(persisted, hasLength(1));
    expect(persisted.single.id, 'doc-2');
    expect(persisted.single.metadata.title, 'Keep Me');
  });

  testWidgets('refresh action reloads the library from local storage', (
    tester,
  ) async {
    final store = InMemoryFileStore();
    final repository = FileStoreDocumentRepository(store);
    await _pumpApp(tester, repository);

    expect(find.text('No documents yet'), findsOneWidget);

    await repository.create(_document('doc-1', title: 'Added Later'));
    await tester.pump();
    expect(find.text('Added Later'), findsNothing);

    await tester.tap(find.byTooltip('Refresh documents'));
    await _settle(tester);

    expect(find.text('No documents yet'), findsNothing);
    expect(find.text('Added Later'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
  });

  testWidgets('startup load failure shows retry state and recovers', (
    tester,
  ) async {
    final store = InMemoryFileStore();
    await store.writeBytes(
      _documentPathForId('doc-1'),
      utf8.encode('{'),
    );
    final repository = FileStoreDocumentRepository(store);

    await _pumpApp(tester, repository);

    expect(find.text("Couldn't load documents"), findsOneWidget);
    expect(
      find.textContaining('could not be read from local storage'),
      findsOneWidget,
    );
    expect(find.byKey(DocumentLibraryPage.retryButtonKey), findsOneWidget);
    expect(find.text('No documents yet'), findsNothing);

    await store.delete(_documentPathForId('doc-1'));
    await tester.tap(find.byKey(DocumentLibraryPage.retryButtonKey));
    await _settle(tester);

    expect(find.text("Couldn't load documents"), findsNothing);
    expect(find.text('No documents yet'), findsOneWidget);
  });

  testWidgets('failed refresh keeps the loaded library with an error banner', (
    tester,
  ) async {
    final store = InMemoryFileStore();
    final repository = FileStoreDocumentRepository(store);
    await repository.create(_document('doc-1', title: 'Field Notes'));
    await _pumpApp(tester, repository);

    expect(find.text('Field Notes'), findsOneWidget);

    await store.writeBytes(
      _documentPathForId('doc-2'),
      utf8.encode('{'),
    );
    await tester.tap(find.byTooltip('Refresh documents'));
    await _settle(tester);

    expect(find.byKey(DocumentLibraryPage.staleBannerKey), findsOneWidget);
    expect(find.text("Couldn't refresh documents"), findsOneWidget);
    expect(
      find.textContaining('Showing the last loaded library'),
      findsOneWidget,
    );
    expect(find.text('Field Notes'), findsOneWidget);

    await store.delete(_documentPathForId('doc-2'));
    await tester.tap(find.byKey(DocumentLibraryPage.retryButtonKey));
    await _settle(tester);

    expect(find.byKey(DocumentLibraryPage.staleBannerKey), findsNothing);
    expect(find.text('Field Notes'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
  });

  testWidgets('creates a new document from Home and persists it locally', (
    tester,
  ) async {
    final store = InMemoryFileStore();
    final repository = FileStoreDocumentRepository(store);
    await _pumpApp(tester, repository);

    expect(find.text('No documents yet'), findsOneWidget);
    await tester.tap(find.byKey(DocumentLibraryPage.createButtonKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(NewDocumentDialog.titleFieldKey),
      '  Project Plan  ',
    );
    await tester.tap(find.byKey(NewDocumentDialog.createButtonKey));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('No documents yet'), findsNothing);
    expect(find.text('Document library'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
    expect(find.text('Project Plan'), findsOneWidget);
    expect(find.textContaining('Created · Updated'), findsOneWidget);
    expect(find.text('Created "Project Plan"'), findsOneWidget);

    final persisted = await FileStoreDocumentRepository(store).list();
    expect(persisted, hasLength(1));
    final created = persisted.single;
    expect(created.metadata.title, 'Project Plan');
    expect(created.metadata.authors, isEmpty);
    expect(created.metadata.createdAt.isUtc, isTrue);
    expect(created.metadata.updatedAt, created.metadata.createdAt);
    expect(created.provenance.source, DocumentSourceType.created);
    expect(created.pages, isEmpty);
    expect(created.sections, hasLength(1));
    expect(created.sections.single.blocks, isEmpty);
  });

  testWidgets('adds a paragraph note and loads it again from local storage', (
    tester,
  ) async {
    final store = InMemoryFileStore();
    final repository = FileStoreDocumentRepository(store);
    final noteRepository = FileStoreDocumentNoteRepository(store);
    final original = _document('doc-1', title: 'Field Notes');
    await repository.create(original);
    await _pumpApp(tester, repository, documentNoteRepository: noteRepository);

    await tester.tap(
      find.byKey(const ValueKey<String>('document-card-doc-1')),
    );
    await _settle(tester);

    await tester.tap(
      find.byKey(DocumentViewerPage.noteButtonKey('block-doc-1')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(DocumentNoteDialog.textFieldKey),
      '  Remember this  ',
    );
    await tester.tap(find.byKey(DocumentNoteDialog.saveButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Remember this'), findsOneWidget);
    expect(find.text('Note saved'), findsOneWidget);
    final saved = await FileStoreDocumentNoteRepository(store).read('doc-1');
    expect(saved, hasLength(1));
    expect(saved.single.paragraphId, 'block-doc-1');
    expect(saved.single.text, 'Remember this');
    expect(await FileStoreDocumentRepository(store).read('doc-1'), original);

    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    await tester.tap(
      find.byKey(const ValueKey<String>('document-card-doc-1')),
    );
    await _settle(tester);

    expect(find.byType(DocumentViewerPage), findsOneWidget);
    expect(find.text('Remember this'), findsOneWidget);
    expect(find.byTooltip('Edit note'), findsOneWidget);
  });
}
