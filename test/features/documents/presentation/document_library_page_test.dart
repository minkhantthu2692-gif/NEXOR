import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/design_system/design_system.dart';
import 'package:universal_document_studio/features/documents/application/document_content_editor.dart';
import 'package:universal_document_studio/features/documents/application/document_library_controller.dart';
import 'package:universal_document_studio/features/documents/application/document_note_editor.dart';
import 'package:universal_document_studio/features/documents/application/document_renamer.dart';
import 'package:universal_document_studio/features/documents/application/new_document_factory.dart';
import 'package:universal_document_studio/features/documents/domain/document.dart';
import 'package:universal_document_studio/features/documents/domain/document_block.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_highlight.dart';
import 'package:universal_document_studio/features/documents/domain/document_highlight_repository.dart';
import 'package:universal_document_studio/features/documents/domain/document_metadata.dart';
import 'package:universal_document_studio/features/documents/domain/document_note.dart';
import 'package:universal_document_studio/features/documents/domain/document_note_repository.dart';
import 'package:universal_document_studio/features/documents/domain/document_page.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';
import 'package:universal_document_studio/features/documents/domain/document_repository.dart';
import 'package:universal_document_studio/features/documents/domain/document_section.dart';
import 'package:universal_document_studio/features/documents/domain/paragraph_alignment.dart';
import 'package:universal_document_studio/features/documents/domain/text_run.dart';
import 'package:universal_document_studio/features/documents/presentation/delete_document_dialog.dart';
import 'package:universal_document_studio/features/documents/presentation/document_editor_page.dart';
import 'package:universal_document_studio/features/documents/presentation/document_library_page.dart';
import 'package:universal_document_studio/features/documents/presentation/document_note_dialog.dart';
import 'package:universal_document_studio/features/documents/presentation/document_viewer_page.dart';
import 'package:universal_document_studio/features/documents/presentation/new_document_dialog.dart';
import 'package:universal_document_studio/features/documents/presentation/rename_document_dialog.dart';

final _createdAt = DateTime.utc(2026, 12, 24, 10, 30);
final _importedAt = DateTime.utc(2026, 12, 24, 10, 29, 30);
final _updatedAt = DateTime.utc(2026, 12, 24, 11, 45);
final _renamedAt = DateTime.utc(2026, 12, 25, 12);

final class _FakeDocumentRepository implements DocumentRepository {
  _FakeDocumentRepository({List<Document> documents = const <Document>[]})
      : documents = List<Document>.of(documents);

  final List<Document> documents;
  final List<Document> createCalls = <Document>[];
  final List<Document> updateCalls = <Document>[];
  final List<String> deleteCalls = <String>[];
  final List<String> readCalls = <String>[];
  Completer<List<Document>>? pendingList;
  Completer<void>? pendingCreate;
  Completer<void>? pendingUpdate;
  Completer<void>? pendingDelete;
  Completer<Document>? pendingRead;
  Object? listError;
  Object? createError;
  Object? updateError;
  Object? deleteError;
  Object? readError;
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
    createCalls.add(document);
    final pending = pendingCreate;
    if (pending != null) {
      await pending.future;
    }
    final error = createError;
    if (error != null) {
      throw error;
    }
    if (documents.any((existing) => existing.id == document.id)) {
      throw DocumentAlreadyExistsException(document.id);
    }
    documents.add(document);
  }

  @override
  Future<Document> read(String id) async {
    readCalls.add(id);
    final pending = pendingRead;
    if (pending != null) {
      return pending.future;
    }
    final error = readError;
    if (error != null) {
      throw error;
    }
    return documents.firstWhere(
      (document) => document.id == id,
      orElse: () => throw DocumentNotFoundException(id),
    );
  }

  @override
  Future<void> update(Document document) async {
    updateCalls.add(document);
    final pending = pendingUpdate;
    if (pending != null) {
      await pending.future;
    }
    final error = updateError;
    if (error != null) {
      throw error;
    }
    final index = documents.indexWhere(
      (existing) => existing.id == document.id,
    );
    if (index < 0) {
      throw DocumentNotFoundException(document.id);
    }
    documents[index] = document;
  }

  @override
  Future<void> delete(String id) async {
    deleteCalls.add(id);
    final pending = pendingDelete;
    if (pending != null) {
      await pending.future;
    }
    final error = deleteError;
    if (error != null) {
      throw error;
    }
    final index = documents.indexWhere((document) => document.id == id);
    if (index < 0) {
      throw DocumentNotFoundException(id);
    }
    documents.removeAt(index);
  }
}

final class _FakeDocumentNoteRepository implements DocumentNoteRepository {
  _FakeDocumentNoteRepository({
    Map<String, List<DocumentNote>> notes =
        const <String, List<DocumentNote>>{},
  }) : notes = <String, List<DocumentNote>>{
          for (final entry in notes.entries)
            entry.key: List<DocumentNote>.of(entry.value),
        };

  final Map<String, List<DocumentNote>> notes;
  final List<String> readCalls = <String>[];
  final List<String> writeDocumentIds = <String>[];
  final List<List<DocumentNote>> writeCalls = <List<DocumentNote>>[];
  final List<String> deleteCalls = <String>[];
  Object? readError;
  Object? writeError;
  Object? deleteError;

  @override
  Future<List<DocumentNote>> read(String documentId) async {
    readCalls.add(documentId);
    final error = readError;
    if (error != null) {
      throw error;
    }
    return List<DocumentNote>.of(notes[documentId] ?? const <DocumentNote>[]);
  }

  @override
  Future<void> write(String documentId, List<DocumentNote> notes) async {
    writeDocumentIds.add(documentId);
    writeCalls.add(List<DocumentNote>.of(notes));
    final error = writeError;
    if (error != null) {
      throw error;
    }
    this.notes[documentId] = List<DocumentNote>.of(notes);
  }

  @override
  Future<void> delete(String documentId) async {
    deleteCalls.add(documentId);
    final error = deleteError;
    if (error != null) {
      throw error;
    }
    notes.remove(documentId);
  }
}

final class _FakeDocumentHighlightRepository
    implements DocumentHighlightRepository {
  _FakeDocumentHighlightRepository({
    Map<String, List<DocumentHighlight>> highlights =
        const <String, List<DocumentHighlight>>{},
  }) : highlights = <String, List<DocumentHighlight>>{
          for (final entry in highlights.entries)
            entry.key: List<DocumentHighlight>.of(entry.value),
        };

  final Map<String, List<DocumentHighlight>> highlights;
  final List<String> readCalls = <String>[];
  final List<String> writeDocumentIds = <String>[];
  final List<List<DocumentHighlight>> writeCalls = <List<DocumentHighlight>>[];
  final List<String> deleteCalls = <String>[];
  Object? readError;
  Object? writeError;
  Object? deleteError;

  @override
  Future<List<DocumentHighlight>> read(String documentId) async {
    readCalls.add(documentId);
    final error = readError;
    if (error != null) {
      throw error;
    }
    return List<DocumentHighlight>.of(
      highlights[documentId] ?? const <DocumentHighlight>[],
    );
  }

  @override
  Future<void> write(
    String documentId,
    List<DocumentHighlight> highlights,
  ) async {
    writeDocumentIds.add(documentId);
    writeCalls.add(List<DocumentHighlight>.of(highlights));
    final error = writeError;
    if (error != null) {
      throw error;
    }
    this.highlights[documentId] = List<DocumentHighlight>.of(highlights);
  }

  @override
  Future<void> delete(String documentId) async {
    deleteCalls.add(documentId);
    final error = deleteError;
    if (error != null) {
      throw error;
    }
    highlights.remove(documentId);
  }
}

DocumentHighlight _highlight(String paragraphId) {
  return DocumentHighlight(paragraphId: paragraphId);
}

Document _document(
  String id, {
  required String title,
  List<String> authors = const <String>[],
  DocumentSourceType source = DocumentSourceType.imported,
  DateTime? updatedAt,
  List<DocumentPage> pages = const <DocumentPage>[],
  List<String>? bodyRuns,
  List<DocumentSection>? sections,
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
    pages: pages,
    sections: sections ??
        <DocumentSection>[
          DocumentSection(
            id: 'section-$id',
            blocks: <DocumentBlock>[
              ParagraphBlock(
                id: 'block-$id',
                runs: <TextRun>[
                  for (final text in bodyRuns ?? <String>['Body of $id'])
                    TextRun(text: text),
                ],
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

NewDocumentFactory _newDocumentFactory({
  String id = 'doc-created',
  DateTime? now,
}) {
  return NewDocumentFactory(
    clock: () => now ?? _updatedAt,
    idGenerator: (_) => id,
  );
}

Future<void> _pumpLibrary(
  WidgetTester tester,
  DocumentLibraryController controller, {
  NewDocumentFactory? newDocumentFactory,
  DocumentRenamer? documentRenamer,
  DocumentNoteRepository? documentNoteRepository,
  DocumentNoteEditor? documentNoteEditor,
  DocumentHighlightRepository? documentHighlightRepository,
  DocumentContentEditor? documentContentEditor,
}) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: NexorTheme.light(),
      home: Scaffold(
        body: DocumentLibraryPage(
          controller: controller,
          newDocumentFactory: newDocumentFactory,
          documentRenamer: documentRenamer,
          documentNoteRepository: documentNoteRepository,
          documentNoteEditor: documentNoteEditor,
          documentHighlightRepository: documentHighlightRepository,
          documentContentEditor: documentContentEditor,
        ),
      ),
    ),
  );
}

DocumentRenamer _documentRenamer() {
  return DocumentRenamer(clock: () => _renamedAt);
}

Future<void> _openCreateDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentLibraryPage.createButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _submitTitle(WidgetTester tester, String title) async {
  await tester.enterText(
    find.byKey(NewDocumentDialog.titleFieldKey),
    title,
  );
  await tester.tap(find.byKey(NewDocumentDialog.createButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _openDocumentCard(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(ValueKey<String>('document-card-$id')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _tapBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _openRenameDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.renameButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _submitRename(WidgetTester tester, String title) async {
  await tester.enterText(
    find.byKey(RenameDocumentDialog.titleFieldKey),
    title,
  );
  await tester.tap(find.byKey(RenameDocumentDialog.renameButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _openDeleteDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.deleteButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _confirmDelete(WidgetTester tester) async {
  await tester.tap(find.byKey(DeleteDocumentDialog.deleteButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _openContents(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.contentsButtonKey));
  await tester.pumpAndSettle();
}

void _expectContentsRow(
  WidgetTester tester,
  String sectionId,
  ColorScheme colorScheme, {
  required bool isCurrent,
}) {
  final row = find.byKey(
    ValueKey<String>('document-viewer-contents-item-$sectionId'),
  );
  final tile = tester.widget<ListTile>(row);
  expect(tile.selected, isCurrent);
  expect(tile.selectedTileColor, colorScheme.secondaryContainer);
  expect(tile.selectedColor, colorScheme.onSecondaryContainer);
  expect(
    tester.getSemantics(row),
    isSemantics(
      isSelected: isCurrent,
      hasSelectedState: true,
    ),
  );
}

void _expectCurrentSectionTitle(
  WidgetTester tester,
  String title, {
  bool isCurrentSection = true,
}) {
  final finder = find.byKey(DocumentViewerPage.currentSectionTitleKey);
  expect(finder, findsOneWidget);
  final text = tester.widget<Text>(finder);
  expect(text.data, title);
  expect(
    text.semanticsLabel,
    isCurrentSection ? 'Current section: $title' : isNull,
  );
}

Future<void> _openSearch(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.searchButtonKey));
  await tester.pumpAndSettle();
}

final _noteCreatedAt = DateTime.utc(2026, 12, 26, 9);

DocumentNote _note(
  String id,
  String paragraphId,
  String text, {
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  return DocumentNote(
    id: id,
    paragraphId: paragraphId,
    text: text,
    createdAt: createdAt ?? _noteCreatedAt,
    updatedAt: updatedAt ?? _noteCreatedAt,
  );
}

DocumentNoteEditor _noteEditor({
  List<String> ids = const <String>['note-1', 'note-2'],
}) {
  var index = 0;
  return DocumentNoteEditor(
    clock: () => DateTime.utc(2026, 12, 26, 10),
    idGenerator: (_) => ids[index++ % ids.length],
  );
}

Future<void> _openNoteDialog(
  WidgetTester tester,
  String paragraphId,
) async {
  await tester.tap(find.byKey(DocumentViewerPage.noteButtonKey(paragraphId)));
  await tester.pumpAndSettle();
}

Future<void> _openEditNoteDialog(WidgetTester tester, String noteId) async {
  await tester.tap(find.byKey(DocumentViewerPage.noteEditButtonKey(noteId)));
  await tester.pumpAndSettle();
}

Future<void> _submitNote(WidgetTester tester, String text) async {
  await tester.enterText(
    find.byKey(DocumentNoteDialog.textFieldKey),
    text,
  );
  await tester.tap(find.byKey(DocumentNoteDialog.saveButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _openNotesOverview(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.notesButtonKey));
  await tester.pumpAndSettle();
}

double _scrollReadingProgress(ScrollableState scrollable) {
  final position = scrollable.position;
  if (position.maxScrollExtent <= 0) {
    return 1;
  }
  return (position.pixels / position.maxScrollExtent)
      .clamp(0.0, 1.0)
      .toDouble();
}

void _expectReadingProgress(WidgetTester tester, double expected) {
  final finder = find.byKey(DocumentViewerPage.readingProgressKey);
  expect(finder, findsOneWidget);
  final indicator = tester.widget<LinearProgressIndicator>(finder);
  expect(indicator.value, closeTo(expected, 0.0001));
  expect(indicator.minHeight, NexorSpacing.xs);
  expect(indicator.semanticsLabel, 'Reading progress');
  final percent = '${(expected * 100).round()}%';
  expect(indicator.semanticsValue, percent);
  expect(
    tester.getSemantics(finder),
    isSemantics(
      label: 'Reading progress',
      value: percent,
      minValue: '0',
      maxValue: '100',
      role: ui.SemanticsRole.progressBar,
    ),
  );
}

Future<void> _enterSearch(WidgetTester tester, String query) async {
  await tester.enterText(
    find.byKey(DocumentViewerPage.searchFieldKey),
    query,
  );
  await tester.pumpAndSettle();
}

Future<void> _tapSearchNext(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.searchNextButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _tapSearchPrevious(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.searchPreviousButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _tapSearchClear(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.searchClearButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _closeSearch(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.searchButtonKey));
  await tester.pumpAndSettle();
}

List<TextSpan> _searchHighlightSpans(
  WidgetTester tester,
  String paragraphId,
) {
  final paragraph = tester.widget<Text>(
    find.byKey(ValueKey<String>('document-viewer-paragraph-$paragraphId')),
  );
  final rootSpan = paragraph.textSpan;
  if (rootSpan is! TextSpan) {
    return const <TextSpan>[];
  }
  return <TextSpan>[
    for (final span in rootSpan.children ?? const <InlineSpan>[])
      if (span is TextSpan && span.style?.backgroundColor != null) span,
  ];
}

void _expectCurrentSearchHighlight(TextSpan span, ColorScheme colorScheme) {
  expect(span.style?.backgroundColor, colorScheme.primaryContainer);
  expect(span.style?.color, colorScheme.onPrimaryContainer);
  expect(span.style?.fontWeight, FontWeight.w600);
}

void _expectOtherSearchHighlight(TextSpan span, ColorScheme colorScheme) {
  expect(span.style?.backgroundColor, colorScheme.secondaryContainer);
  expect(span.style?.color, colorScheme.onSecondaryContainer);
  expect(span.style?.fontWeight, isNull);
}

void _expectSavedRangeHighlight(TextSpan span, ColorScheme colorScheme) {
  expect(span.style?.backgroundColor, colorScheme.primaryContainer);
  expect(span.style?.color, colorScheme.onPrimaryContainer);
  expect(span.style?.fontWeight, isNull);
}

List<TextSpan> _paragraphSpans(
  WidgetTester tester,
  String paragraphId,
) {
  final paragraph = tester.widget<Text>(
    find.byKey(ValueKey<String>('document-viewer-paragraph-$paragraphId')),
  );
  final rootSpan = paragraph.textSpan;
  if (rootSpan is! TextSpan) {
    return const <TextSpan>[];
  }
  return <TextSpan>[
    for (final span in rootSpan.children ?? const <InlineSpan>[])
      if (span is TextSpan) span,
  ];
}

Offset _paragraphCharacterCenter(
  WidgetTester tester,
  String paragraphId,
  int offset,
) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(
      of: find.byKey(
        ValueKey<String>('document-viewer-paragraph-$paragraphId'),
      ),
      matching: find.byType(RichText),
    ),
  );
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: offset, extentOffset: offset + 1),
  );
  expect(boxes, isNotEmpty);
  final box = boxes.first;
  return paragraph.localToGlobal(
    Offset((box.left + box.right) / 2, (box.top + box.bottom) / 2),
  );
}

Future<void> _longPressParagraphCharacter(
  WidgetTester tester,
  String paragraphId,
  int offset,
) async {
  await tester.longPressAt(
    _paragraphCharacterCenter(tester, paragraphId, offset),
  );
  await tester.pumpAndSettle();
}

DocumentSection _longSection(String id, String title) {
  return DocumentSection(
    id: id,
    title: title,
    blocks: <DocumentBlock>[
      for (var index = 0; index < 30; index++)
        ParagraphBlock(
          id: '$id-block-$index',
          runs: <TextRun>[TextRun(text: '$title paragraph $index')],
        ),
    ],
  );
}

DocumentSection _longUntitledSection(String id, String prefix) {
  return DocumentSection(
    id: id,
    blocks: <DocumentBlock>[
      for (var index = 0; index < 30; index++)
        ParagraphBlock(
          id: '$id-block-$index',
          runs: <TextRun>[TextRun(text: '$prefix paragraph $index')],
        ),
    ],
  );
}

List<DocumentBlock> _pageParagraphs(
  String idPrefix,
  String textPrefix,
  String pageId, {
  int count = 40,
}) {
  return <DocumentBlock>[
    for (var index = 0; index < count; index++)
      ParagraphBlock(
        id: '$idPrefix-$index',
        pageId: pageId,
        runs: <TextRun>[TextRun(text: '$textPrefix paragraph $index')],
      ),
  ];
}

void _expectPageIndicator(
  WidgetTester tester,
  String label, {
  String? positionLabel,
}) {
  final indicator = tester.widget<Text>(
    find.byKey(DocumentViewerPage.pageIndicatorKey),
  );
  expect(indicator.data, label);
  if (positionLabel != null) {
    expect(find.text(positionLabel), findsOneWidget);
  }
}

bool _isPageButtonEnabled(WidgetTester tester, Key key) {
  return tester.widget<IconButton>(find.byKey(key)).onPressed != null;
}

Future<void> _openZoomMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(DocumentViewerPage.zoomButtonKey));
  await tester.pumpAndSettle();
}

String _zoomTooltip(WidgetTester tester) {
  return tester
      .widget<IconButton>(find.byKey(DocumentViewerPage.zoomButtonKey))
      .tooltip!;
}

int _zoomPercent(WidgetTester tester) {
  final digits = _zoomTooltip(tester).replaceAll(RegExp(r'[^0-9]'), '');
  return int.parse(digits);
}

double _paragraphFontSize(WidgetTester tester, String paragraphId) {
  final context = tester.element(
    find.byKey(ValueKey<String>('document-viewer-paragraph-$paragraphId')),
  );
  return MediaQuery.of(context).textScaler.scale(16);
}

Future<void> _tapZoomIn(WidgetTester tester) async {
  await _openZoomMenu(tester);
  await tester.tap(find.byKey(DocumentViewerPage.zoomInButtonKey));
  await tester.pumpAndSettle();
}

Future<void> _tapZoomOut(WidgetTester tester) async {
  await _openZoomMenu(tester);
  await tester.tap(find.byKey(DocumentViewerPage.zoomOutButtonKey));
  await tester.pumpAndSettle();
}

bool _isMenuItemEnabled(WidgetTester tester, Key key) {
  return tester.widget<MenuItemButton>(find.byKey(key)).onPressed != null;
}

bool _isFitOptionSelected(WidgetTester tester, Key key) {
  final icon = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Icon),
  );
  return tester.widget<Icon>(icon).icon == Icons.check;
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
    expect(find.byKey(DocumentLibraryPage.createButtonKey), findsNothing);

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
    expect(find.byKey(DocumentLibraryPage.createButtonKey), findsOneWidget);
    expect(find.text('New document'), findsOneWidget);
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
    expect(find.byKey(DocumentLibraryPage.createButtonKey), findsNothing);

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
    expect(find.byKey(DocumentLibraryPage.createButtonKey), findsNothing);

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

  testWidgets('opens a read-only document viewer from a card and returns', (
    tester,
  ) async {
    final document = _document(
      'doc-a',
      title: 'Alpha Draft',
      authors: const <String>['Ada Lovelace'],
      bodyRuns: const <String>['First run ', 'and second run.'],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    )..pendingRead = Completer<Document>();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    expect(find.text('Alpha Draft'), findsOneWidget);

    await _openDocumentCard(tester, 'doc-a');

    expect(find.byType(DocumentViewerPage), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.loadingViewKey), findsOneWidget);
    expect(find.text('Loading document…'), findsOneWidget);
    expect(repository.readCalls, <String>['doc-a']);
    expect(find.text('Alpha Draft'), findsNothing);
    expect(find.byKey(DocumentViewerPage.readingProgressKey), findsNothing);

    repository.pendingRead!.complete(document);
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.loadingViewKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.contentKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.readingProgressKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.pageNavigationBarKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.titleKey), findsOneWidget);
    expect(find.text('Alpha Draft'), findsOneWidget);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(
      find.text('Imported · Updated ${_updatedLabel()}'),
      findsOneWidget,
    );
    expect(find.text('First run and second run.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byIcon(Icons.edit), findsNothing);

    await _tapBack(tester);

    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.byKey(DocumentLibraryPage.listKey), findsOneWidget);
    expect(find.text('Document library'), findsOneWidget);
    expect(repository.readCalls, hasLength(1));
  });

  testWidgets('shows empty-content guidance for a document with no text', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-empty',
          title: 'Blank Draft',
          source: DocumentSourceType.created,
          sections: <DocumentSection>[
            DocumentSection(
              id: 'section-doc-empty',
              blocks: const <DocumentBlock>[],
            ),
          ],
        ),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-empty');
    await _settle(tester);

    expect(find.byType(DocumentViewerPage), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.emptyContentKey), findsOneWidget);
    expect(find.text('No content yet'), findsOneWidget);
    expect(
      find.text('This document has no text content yet.'),
      findsOneWidget,
    );
    expect(find.text('Blank Draft'), findsOneWidget);
    expect(
      find.text('Created · Updated ${_updatedLabel()}'),
      findsOneWidget,
    );
    expect(find.byKey(DocumentViewerPage.errorViewKey), findsNothing);
    _expectReadingProgress(tester, 1);
    _expectCurrentSectionTitle(tester, 'Document', isCurrentSection: false);
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.maxScrollExtent, 0);
    semantics.dispose();
  });

  testWidgets('shows a viewer error and retry reloads the document', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Alpha Draft'),
      ],
    )..readError = const DocumentStorageException('read');
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    expect(repository.readCalls, hasLength(1));
    expect(find.byKey(DocumentViewerPage.errorViewKey), findsOneWidget);
    expect(find.text("Couldn't open document"), findsOneWidget);
    expect(
      find.textContaining('could not be read from local storage'),
      findsOneWidget,
    );
    expect(find.byKey(DocumentViewerPage.retryButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.contentKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.readingProgressKey), findsNothing);

    repository.readError = null;
    await tester.tap(find.byKey(DocumentViewerPage.retryButtonKey));
    await _settle(tester);

    expect(repository.readCalls, hasLength(2));
    expect(find.byKey(DocumentViewerPage.errorViewKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.contentKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.readingProgressKey), findsOneWidget);
    expect(find.text('Alpha Draft'), findsOneWidget);
    expect(find.text('Body of doc-a'), findsOneWidget);
  });

  testWidgets('explains when a document was saved by a newer version', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Future Doc'),
      ],
    )..readError = const UnsupportedDocumentSchemaException(
        foundVersion: 2,
        supportedVersion: 1,
      );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.errorViewKey), findsOneWidget);
    expect(find.text("Couldn't open document"), findsOneWidget);
    expect(
      find.textContaining('saved by a newer version of NEXOR'),
      findsOneWidget,
    );
    expect(find.byKey(DocumentViewerPage.retryButtonKey), findsOneWidget);
  });

  testWidgets(
      'opens the table of contents, lists visible sections with an untitled '
      'fallback, and jumps to one', (tester) async {
    final document = _document(
      'doc-a',
      title: 'Long Notes',
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-untitled',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'block-untitled',
              runs: <TextRun>[TextRun(text: 'Untitled body')],
            ),
          ],
        ),
        _longSection('sec-a', 'Overview'),
        _longSection('sec-b', 'Details'),
        _longSection('sec-c', 'Appendix'),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    )..pendingRead = Completer<Document>();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');

    expect(find.byKey(DocumentViewerPage.searchButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.contentsButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsNothing);

    repository.pendingRead!.complete(document);
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.searchButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.contentsButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsOneWidget);
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, 0);
    final appendixTitle = find.byKey(
      const ValueKey<String>('document-viewer-section-sec-c'),
    );
    final beforeTop = tester.getTopLeft(appendixTitle).dy;
    expect(beforeTop, greaterThan(1200));

    await _openContents(tester);

    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsOneWidget);
    expect(find.text('Contents'), findsOneWidget);
    expect(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-untitled'),
      ),
      findsOneWidget,
    );
    expect(find.text('Untitled section 1'), findsOneWidget);
    for (final sectionId in <String>['sec-a', 'sec-b', 'sec-c']) {
      expect(
        find.byKey(
          ValueKey<String>('document-viewer-contents-item-$sectionId'),
        ),
        findsOneWidget,
      );
    }

    await tester.tap(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-c'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);
    expect(scrollable.position.pixels, greaterThan(0));
    final afterTop = tester.getTopLeft(appendixTitle).dy;
    expect(afterTop, lessThan(beforeTop));
    expect(afterTop, greaterThanOrEqualTo(0));
    expect(afterTop, lessThan(400));
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsOneWidget);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'tracks the current section while scrolling and highlights its '
      'contents row', (tester) async {
    final semantics = tester.ensureSemantics();

    final document = _document(
      'doc-a',
      title: 'Long Notes',
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-untitled',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'block-untitled',
              runs: <TextRun>[TextRun(text: 'Untitled body')],
            ),
          ],
        ),
        _longSection('sec-a', 'Overview'),
        _longSection('sec-b', 'Details'),
        _longSection('sec-c', 'Appendix'),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    final colorScheme = Theme.of(
      tester.element(find.byKey(DocumentViewerPage.contentKey)),
    ).colorScheme;
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );

    await _openContents(tester);
    _expectContentsRow(tester, 'sec-a', colorScheme, isCurrent: true);
    _expectContentsRow(tester, 'sec-b', colorScheme, isCurrent: false);
    _expectContentsRow(tester, 'sec-c', colorScheme, isCurrent: false);

    await tester.tap(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-b'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);

    await _openContents(tester);
    _expectContentsRow(tester, 'sec-a', colorScheme, isCurrent: false);
    _expectContentsRow(tester, 'sec-b', colorScheme, isCurrent: true);
    _expectContentsRow(tester, 'sec-c', colorScheme, isCurrent: false);

    await tester.tap(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-c'),
      ),
    );
    await tester.pumpAndSettle();

    await _openContents(tester);
    _expectContentsRow(tester, 'sec-a', colorScheme, isCurrent: false);
    _expectContentsRow(tester, 'sec-b', colorScheme, isCurrent: false);
    _expectContentsRow(tester, 'sec-c', colorScheme, isCurrent: true);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);

    final bottomOffset = scrollable.position.pixels;
    expect(bottomOffset, greaterThan(0));
    await tester.drag(
      find.byKey(DocumentViewerPage.contentKey),
      const Offset(0, 8000),
    );
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, 0);
    expect(scrollable.position.pixels, lessThan(bottomOffset));

    await _openContents(tester);
    _expectContentsRow(tester, 'sec-a', colorScheme, isCurrent: true);
    _expectContentsRow(tester, 'sec-b', colorScheme, isCurrent: false);
    _expectContentsRow(tester, 'sec-c', colorScheme, isCurrent: false);
    semantics.dispose();

    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'shows the current section in the app bar while scrolling and '
      'navigating', (tester) async {
    final document = _document(
      'doc-a',
      title: 'Long Notes',
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-untitled',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'block-untitled',
              runs: <TextRun>[TextRun(text: 'Untitled body')],
            ),
          ],
        ),
        _longSection('sec-a', 'Overview'),
        _longSection('sec-b', 'Details'),
        _longSection('sec-c', 'Appendix'),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);
    _expectCurrentSectionTitle(tester, 'Overview');

    await _openContents(tester);
    await tester.tap(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-b'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);
    _expectCurrentSectionTitle(tester, 'Details');

    await _openContents(tester);
    await tester.tap(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-c'),
      ),
    );
    await tester.pumpAndSettle();
    _expectCurrentSectionTitle(tester, 'Appendix');

    await tester.drag(
      find.byKey(DocumentViewerPage.contentKey),
      const Offset(0, 8000),
    );
    await tester.pumpAndSettle();
    _expectCurrentSectionTitle(tester, 'Overview');

    await _openSearch(tester);
    await _enterSearch(tester, 'Details paragraph 0');
    expect(find.text('1 of 1 match'), findsOneWidget);
    _expectCurrentSectionTitle(tester, 'Details');

    await tester.enterText(
      find.byKey(DocumentViewerPage.searchFieldKey),
      'Appendix paragraph 0',
    );
    await tester.pumpAndSettle();
    expect(find.text('1 of 1 match'), findsOneWidget);
    _expectCurrentSectionTitle(tester, 'Appendix');

    await _closeSearch(tester);
    _expectCurrentSectionTitle(tester, 'Appendix');

    await _openContents(tester);
    final currentRow = tester.widget<ListTile>(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-c'),
      ),
    );
    expect(currentRow.selected, isTrue);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'tracks reading progress while scrolling, jumping contents, and '
      'searching', (tester) async {
    final semantics = tester.ensureSemantics();
    final document = _document(
      'doc-a',
      title: 'Long Notes',
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-untitled',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'block-untitled',
              runs: <TextRun>[TextRun(text: 'Untitled body')],
            ),
          ],
        ),
        _longSection('sec-a', 'Overview'),
        _longSection('sec-b', 'Details'),
        _longSection('sec-c', 'Appendix'),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, 0);
    _expectReadingProgress(tester, 0);
    _expectCurrentSectionTitle(tester, 'Overview');

    await _openContents(tester);
    await tester.tap(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-b'),
      ),
    );
    await tester.pumpAndSettle();
    final detailsProgress = _scrollReadingProgress(scrollable);
    expect(detailsProgress, greaterThan(0));
    expect(detailsProgress, lessThan(1));
    _expectReadingProgress(tester, detailsProgress);
    _expectCurrentSectionTitle(tester, 'Details');

    await _openContents(tester);
    await tester.tap(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-c'),
      ),
    );
    await tester.pumpAndSettle();
    final appendixProgress = _scrollReadingProgress(scrollable);
    expect(appendixProgress, greaterThan(detailsProgress));
    expect(appendixProgress, lessThan(1));
    _expectReadingProgress(tester, appendixProgress);
    _expectCurrentSectionTitle(tester, 'Appendix');

    await tester.drag(
      find.byKey(DocumentViewerPage.contentKey),
      const Offset(0, -12000),
    );
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, scrollable.position.maxScrollExtent);
    _expectReadingProgress(tester, 1);
    _expectCurrentSectionTitle(tester, 'Appendix');

    await tester.drag(
      find.byKey(DocumentViewerPage.contentKey),
      const Offset(0, 12000),
    );
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, 0);
    _expectReadingProgress(tester, 0);
    _expectCurrentSectionTitle(tester, 'Overview');

    await _openSearch(tester);
    await _enterSearch(tester, 'Details paragraph 0');
    final searchDetailsProgress = _scrollReadingProgress(scrollable);
    expect(searchDetailsProgress, greaterThan(0));
    expect(searchDetailsProgress, lessThan(1));
    _expectReadingProgress(tester, searchDetailsProgress);
    _expectCurrentSectionTitle(tester, 'Details');
    expect(find.text('1 of 1 match'), findsOneWidget);

    await tester.enterText(
      find.byKey(DocumentViewerPage.searchFieldKey),
      'Appendix paragraph 0',
    );
    await tester.pumpAndSettle();
    final searchAppendixProgress = _scrollReadingProgress(scrollable);
    expect(searchAppendixProgress, greaterThan(searchDetailsProgress));
    expect(searchAppendixProgress, lessThan(1));
    _expectReadingProgress(tester, searchAppendixProgress);
    _expectCurrentSectionTitle(tester, 'Appendix');
    expect(find.text('1 of 1 match'), findsOneWidget);

    await _closeSearch(tester);
    _expectReadingProgress(tester, _scrollReadingProgress(scrollable));
    _expectCurrentSectionTitle(tester, 'Appendix');
    expect(find.byKey(DocumentViewerPage.searchFieldKey), findsNothing);
    semantics.dispose();
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets('tracks reading progress for a document without titled sections',
      (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final document = _document(
      'doc-untitled',
      title: 'Plain Long Notes',
      sections: <DocumentSection>[
        _longUntitledSection('sec-untitled-a', 'First'),
        _longUntitledSection('sec-untitled-b', 'Second'),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-untitled');
    await _settle(tester);

    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, 0);
    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    expect(find.byKey(DocumentViewerPage.contentsButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.searchButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsOneWidget);
    _expectReadingProgress(tester, 0);
    _expectCurrentSectionTitle(tester, 'Document', isCurrentSection: false);

    await tester.drag(
      find.byKey(DocumentViewerPage.contentKey),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    final middleProgress = _scrollReadingProgress(scrollable);
    expect(middleProgress, greaterThan(0));
    expect(middleProgress, lessThan(1));
    _expectReadingProgress(tester, middleProgress);
    _expectCurrentSectionTitle(tester, 'Document', isCurrentSection: false);

    await tester.drag(
      find.byKey(DocumentViewerPage.contentKey),
      const Offset(0, -12000),
    );
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, scrollable.position.maxScrollExtent);
    _expectReadingProgress(tester, 1);
    _expectCurrentSectionTitle(tester, 'Document', isCurrentSection: false);

    await tester.drag(
      find.byKey(DocumentViewerPage.contentKey),
      const Offset(0, 12000),
    );
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, 0);
    _expectReadingProgress(tester, 0);

    await _openSearch(tester);
    await _enterSearch(tester, 'Second paragraph 0');
    final searchProgress = _scrollReadingProgress(scrollable);
    expect(searchProgress, greaterThan(0));
    expect(searchProgress, lessThan(1));
    _expectReadingProgress(tester, searchProgress);
    _expectCurrentSectionTitle(tester, 'Document', isCurrentSection: false);
    expect(find.text('1 of 1 match'), findsOneWidget);

    await _closeSearch(tester);
    _expectReadingProgress(tester, _scrollReadingProgress(scrollable));
    expect(find.byKey(DocumentViewerPage.contentsButtonKey), findsOneWidget);
    semantics.dispose();
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'navigates declared pages and tracks the current page while scrolling '
      'and searching', (tester) async {
    final document = _document(
      'doc-pages',
      title: 'Paged Notes',
      pages: <DocumentPage>[
        DocumentPage(id: 'page-1', label: 'Cover'),
        DocumentPage(id: 'page-2'),
        DocumentPage(id: 'page-3', label: 'Appendix'),
      ],
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-opening',
          title: 'Opening',
          blocks: <DocumentBlock>[
            ..._pageParagraphs('cover', 'Cover', 'page-1', count: 20),
            ..._pageParagraphs('middle', 'Middle', 'page-2', count: 30),
          ],
        ),
        DocumentSection(
          id: 'sec-closing',
          title: 'Closing',
          blocks: _pageParagraphs('closing', 'Closing', 'page-3'),
        ),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-pages');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.pageNavigationBarKey), findsOneWidget);
    _expectPageIndicator(tester, 'Cover', positionLabel: 'Page 1 of 3');
    expect(
      tester
          .widget<IconButton>(
            find.byKey(DocumentViewerPage.previousPageButtonKey),
          )
          .tooltip,
      'Previous page',
    );
    expect(
      tester
          .widget<IconButton>(find.byKey(DocumentViewerPage.nextPageButtonKey))
          .tooltip,
      'Next page',
    );
    expect(
      _isPageButtonEnabled(tester, DocumentViewerPage.previousPageButtonKey),
      isFalse,
    );
    expect(
      _isPageButtonEnabled(tester, DocumentViewerPage.nextPageButtonKey),
      isTrue,
    );
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, 0);
    _expectCurrentSectionTitle(tester, 'Opening');
    _expectReadingProgress(tester, 0);

    await tester.tap(find.byKey(DocumentViewerPage.nextPageButtonKey));
    await tester.pumpAndSettle();

    _expectPageIndicator(tester, 'Page 2 of 3');
    expect(
      _isPageButtonEnabled(tester, DocumentViewerPage.previousPageButtonKey),
      isTrue,
    );
    expect(
      _isPageButtonEnabled(tester, DocumentViewerPage.nextPageButtonKey),
      isTrue,
    );
    final page2Offset = scrollable.position.pixels;
    expect(page2Offset, greaterThan(0));
    _expectCurrentSectionTitle(tester, 'Opening');
    _expectReadingProgress(tester, _scrollReadingProgress(scrollable));

    await tester.tap(find.byKey(DocumentViewerPage.nextPageButtonKey));
    await tester.pumpAndSettle();

    _expectPageIndicator(tester, 'Appendix', positionLabel: 'Page 3 of 3');
    expect(
      _isPageButtonEnabled(tester, DocumentViewerPage.previousPageButtonKey),
      isTrue,
    );
    expect(
      _isPageButtonEnabled(tester, DocumentViewerPage.nextPageButtonKey),
      isFalse,
    );
    expect(scrollable.position.pixels, greaterThan(page2Offset));
    _expectCurrentSectionTitle(tester, 'Closing');
    _expectReadingProgress(tester, _scrollReadingProgress(scrollable));

    await tester.drag(
      find.byKey(DocumentViewerPage.contentKey),
      const Offset(0, 12000),
    );
    await tester.pumpAndSettle();

    expect(scrollable.position.pixels, 0);
    _expectPageIndicator(tester, 'Cover', positionLabel: 'Page 1 of 3');
    expect(
      _isPageButtonEnabled(tester, DocumentViewerPage.previousPageButtonKey),
      isFalse,
    );
    expect(
      _isPageButtonEnabled(tester, DocumentViewerPage.nextPageButtonKey),
      isTrue,
    );
    _expectCurrentSectionTitle(tester, 'Opening');
    _expectReadingProgress(tester, 0);

    await _openSearch(tester);
    await _enterSearch(tester, 'Closing paragraph 0');

    expect(find.text('1 of 1 match'), findsOneWidget);
    _expectPageIndicator(tester, 'Appendix', positionLabel: 'Page 3 of 3');
    _expectCurrentSectionTitle(tester, 'Closing');
    _expectReadingProgress(tester, _scrollReadingProgress(scrollable));

    await _closeSearch(tester);

    _expectPageIndicator(tester, 'Appendix', positionLabel: 'Page 3 of 3');
    _expectCurrentSectionTitle(tester, 'Closing');
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'hides page navigation when pages have no visible linked content or '
      'fewer than two navigable pages', (tester) async {
    final unlinked = _document(
      'doc-unlinked',
      title: 'Alpha Unlinked',
      pages: <DocumentPage>[
        DocumentPage(id: 'page-1'),
        DocumentPage(id: 'page-2'),
      ],
      bodyRuns: const <String>['Unlinked body'],
    );
    final singleNavigable = _document(
      'doc-single',
      title: 'Beta Single',
      pages: <DocumentPage>[
        DocumentPage(id: 'page-1'),
        DocumentPage(id: 'page-2'),
      ],
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-single',
          title: 'Only Page',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'only-page-block',
              pageId: 'page-1',
              runs: <TextRun>[TextRun(text: 'Only linked body')],
            ),
          ],
        ),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[unlinked, singleNavigable],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-unlinked');
    await _settle(tester);

    expect(find.text('Unlinked body'), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.pageNavigationBarKey), findsNothing);

    await _tapBack(tester);
    await _openDocumentCard(tester, 'doc-single');
    await _settle(tester);

    expect(find.text('Only linked body'), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.pageNavigationBarKey), findsNothing);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets('keeps page navigation when the library is stale', (
    tester,
  ) async {
    final document = _document(
      'doc-pages',
      title: 'Field Pages',
      pages: <DocumentPage>[
        DocumentPage(id: 'page-1', label: 'First'),
        DocumentPage(id: 'page-2', label: 'Second'),
      ],
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-first',
          title: 'Opening',
          blocks: _pageParagraphs('first', 'First', 'page-1'),
        ),
        DocumentSection(
          id: 'sec-second',
          title: 'Closing',
          blocks: _pageParagraphs('second', 'Second', 'page-2'),
        ),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    repository.listError = const DocumentOperationException('offline');
    unawaited(controller.refresh());
    await _settle(tester);
    expect(find.byKey(DocumentLibraryPage.staleBannerKey), findsOneWidget);

    await _openDocumentCard(tester, 'doc-pages');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.searchButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.contentsButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.pageNavigationBarKey), findsOneWidget);
    _expectPageIndicator(tester, 'First', positionLabel: 'Page 1 of 2');

    await tester.tap(find.byKey(DocumentViewerPage.nextPageButtonKey));
    await tester.pumpAndSettle();

    _expectPageIndicator(tester, 'Second', positionLabel: 'Page 2 of 2');
    _expectCurrentSectionTitle(tester, 'Closing');
    expect(
      _isPageButtonEnabled(tester, DocumentViewerPage.nextPageButtonKey),
      isFalse,
    );
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets('shows zoom controls only while ready content is visible', (
    tester,
  ) async {
    final loaded = _document('doc-a', title: 'Zoom Loading');
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        loaded,
        _document(
          'doc-empty',
          title: 'Blank Draft',
          source: DocumentSourceType.created,
          sections: <DocumentSection>[
            DocumentSection(
              id: 'section-empty',
              blocks: const <DocumentBlock>[],
            ),
          ],
        ),
        _document('doc-error', title: 'Error Draft'),
      ],
    )..pendingRead = Completer<Document>();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');

    expect(find.byKey(DocumentViewerPage.loadingViewKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.zoomButtonKey), findsNothing);

    repository.pendingRead!.complete(loaded);
    repository.pendingRead = null;
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.zoomButtonKey), findsOneWidget);

    await _tapBack(tester);
    await _openDocumentCard(tester, 'doc-empty');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.emptyContentKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.zoomButtonKey), findsNothing);

    await _tapBack(tester);
    repository
      ..pendingRead = null
      ..readError = const DocumentStorageException('read');
    await _openDocumentCard(tester, 'doc-error');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.errorViewKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.zoomButtonKey), findsNothing);
  });

  testWidgets('zooms viewer content in and out from the zoom menu', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-zoom', title: 'Zoom Notes')],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-zoom');
    await _settle(tester);

    expect(_zoomTooltip(tester), 'Zoom and layout, 100%');
    expect(_paragraphFontSize(tester, 'block-doc-zoom'), 16);

    await _openZoomMenu(tester);

    expect(find.text('Zoom 100%'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.zoomPercentKey)).data,
      'Zoom 100%',
    );
    expect(find.text('Zoom out'), findsOneWidget);
    expect(find.text('Zoom in'), findsOneWidget);
    expect(find.text('Fit width'), findsOneWidget);
    expect(find.text('Fit height'), findsOneWidget);
    expect(
      _isFitOptionSelected(tester, DocumentViewerPage.fitWidthButtonKey),
      isTrue,
    );
    expect(
      _isFitOptionSelected(tester, DocumentViewerPage.fitHeightButtonKey),
      isFalse,
    );
    expect(
      _isMenuItemEnabled(tester, DocumentViewerPage.zoomInButtonKey),
      isTrue,
    );
    expect(
      _isMenuItemEnabled(tester, DocumentViewerPage.zoomOutButtonKey),
      isTrue,
    );

    await tester.tap(find.byKey(DocumentViewerPage.zoomInButtonKey));
    await tester.pumpAndSettle();

    expect(_zoomTooltip(tester), 'Zoom and layout, 125%');
    expect(_paragraphFontSize(tester, 'block-doc-zoom'), 20);
    expect(find.text('Body of doc-zoom'), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.readingProgressKey), findsOneWidget);

    await _tapZoomOut(tester);

    expect(_zoomTooltip(tester), 'Zoom and layout, 100%');
    expect(_paragraphFontSize(tester, 'block-doc-zoom'), 16);

    await _tapZoomOut(tester);

    expect(_zoomTooltip(tester), 'Zoom and layout, 75%');
    expect(_paragraphFontSize(tester, 'block-doc-zoom'), 12);
    expect(find.byKey(DocumentViewerPage.pageNavigationBarKey), findsNothing);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets('clamps viewer zoom between 50% and 200%', (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-zoom', title: 'Zoom Notes')],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-zoom');
    await _settle(tester);

    for (var index = 0; index < 4; index++) {
      await _tapZoomIn(tester);
    }

    expect(_zoomTooltip(tester), 'Zoom and layout, 200%');
    expect(_paragraphFontSize(tester, 'block-doc-zoom'), 32);

    await _openZoomMenu(tester);

    expect(
      _isMenuItemEnabled(tester, DocumentViewerPage.zoomInButtonKey),
      isFalse,
    );
    expect(
      _isMenuItemEnabled(tester, DocumentViewerPage.zoomOutButtonKey),
      isTrue,
    );
    expect(
      _isFitOptionSelected(tester, DocumentViewerPage.fitWidthButtonKey),
      isFalse,
    );
    expect(
      _isFitOptionSelected(tester, DocumentViewerPage.fitHeightButtonKey),
      isFalse,
    );

    await tester.tap(find.byKey(DocumentViewerPage.zoomOutButtonKey));
    await tester.pumpAndSettle();

    expect(_zoomTooltip(tester), 'Zoom and layout, 175%');

    for (var index = 0; index < 5; index++) {
      await _tapZoomOut(tester);
    }

    expect(_zoomTooltip(tester), 'Zoom and layout, 50%');
    expect(_paragraphFontSize(tester, 'block-doc-zoom'), 8);

    await _openZoomMenu(tester);

    expect(
      _isMenuItemEnabled(tester, DocumentViewerPage.zoomOutButtonKey),
      isFalse,
    );
    expect(
      _isMenuItemEnabled(tester, DocumentViewerPage.zoomInButtonKey),
      isTrue,
    );
    await tester.tap(find.byKey(DocumentViewerPage.fitWidthButtonKey));
    await tester.pumpAndSettle();
    expect(_zoomTooltip(tester), 'Zoom and layout, 100%');
  });

  testWidgets(
      'fit width resets zoom and fit height fits long content to the '
      'viewport', (tester) async {
    final longDocument = _document(
      'doc-long',
      title: 'Long Notes',
      sections: <DocumentSection>[_longSection('sec-a', 'Overview')],
    );
    final shortDocument = _document('doc-short', title: 'Short Notes');
    final repository = _FakeDocumentRepository(
      documents: <Document>[longDocument, shortDocument],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-long');
    await _settle(tester);

    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    _expectReadingProgress(tester, 0);

    await _tapZoomIn(tester);
    await _tapZoomIn(tester);

    expect(_zoomTooltip(tester), 'Zoom and layout, 150%');

    await _openZoomMenu(tester);
    await tester.tap(find.byKey(DocumentViewerPage.fitWidthButtonKey));
    await tester.pumpAndSettle();

    expect(_zoomTooltip(tester), 'Zoom and layout, 100%');
    expect(_paragraphFontSize(tester, 'sec-a-block-0'), 16);

    await _openZoomMenu(tester);

    expect(
      _isFitOptionSelected(tester, DocumentViewerPage.fitWidthButtonKey),
      isTrue,
    );
    expect(
      _isFitOptionSelected(tester, DocumentViewerPage.fitHeightButtonKey),
      isFalse,
    );
    expect(
      find.text('Zoom 100%', skipOffstage: false),
      findsOneWidget,
    );

    await tester.tap(find.byKey(DocumentViewerPage.fitHeightButtonKey));
    await tester.pumpAndSettle();

    final fitPercent = _zoomPercent(tester);
    expect(fitPercent, lessThan(100));
    expect(fitPercent, greaterThanOrEqualTo(50));
    expect(scrollable.position.maxScrollExtent, 0);
    _expectReadingProgress(tester, 1);
    _expectCurrentSectionTitle(tester, 'Overview');
    expect(
      tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('document-viewer-paragraph-sec-a-block-0'),
            ),
          )
          .data,
      'Overview paragraph 0',
    );

    await _openZoomMenu(tester);

    expect(
      _isFitOptionSelected(tester, DocumentViewerPage.fitHeightButtonKey),
      isTrue,
    );
    expect(find.text('Zoom $fitPercent%'), findsOneWidget);

    await _openZoomMenu(tester);
    await _tapBack(tester);
    await _openDocumentCard(tester, 'doc-short');
    await _settle(tester);

    expect(_zoomTooltip(tester), 'Zoom and layout, 100%');

    await _openZoomMenu(tester);
    await tester.tap(find.byKey(DocumentViewerPage.fitHeightButtonKey));
    await tester.pumpAndSettle();

    expect(_zoomTooltip(tester), 'Zoom and layout, 100%');
    expect(find.text('Body of doc-short'), findsOneWidget);
    _expectReadingProgress(tester, 1);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'shows a single untitled section in the contents sheet and jumps to it', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-a', title: 'Plain Notes')],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.contentsButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsOneWidget);
    expect(find.text('Body of doc-a'), findsOneWidget);
    _expectCurrentSectionTitle(tester, 'Document', isCurrentSection: false);

    await _openContents(tester);

    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsOneWidget);
    expect(find.text('Untitled section 1'), findsOneWidget);
    final row = find.byKey(
      const ValueKey<String>('document-viewer-contents-item-section-doc-a'),
    );
    expect(row, findsOneWidget);

    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);
    expect(find.text('Body of doc-a'), findsOneWidget);
    _expectCurrentSectionTitle(tester, 'Document', isCurrentSection: false);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'lists untitled-only sections with accessible fallback labels and jumps '
      'to one', (tester) async {
    final semantics = tester.ensureSemantics();
    final document = _document(
      'doc-untitled',
      title: 'Plain Long Notes',
      sections: <DocumentSection>[
        _longUntitledSection('sec-untitled-a', 'First'),
        _longUntitledSection('sec-untitled-b', 'Second'),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-untitled');
    await _settle(tester);

    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, 0);
    expect(find.byKey(DocumentViewerPage.contentsButtonKey), findsOneWidget);
    _expectCurrentSectionTitle(tester, 'Document', isCurrentSection: false);

    await _openContents(tester);

    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsOneWidget);
    final firstRow = find.byKey(
      const ValueKey<String>('document-viewer-contents-item-sec-untitled-a'),
    );
    final secondRow = find.byKey(
      const ValueKey<String>('document-viewer-contents-item-sec-untitled-b'),
    );
    expect(firstRow, findsOneWidget);
    expect(secondRow, findsOneWidget);
    expect(find.text('Untitled section 1'), findsOneWidget);
    expect(find.text('Untitled section 2'), findsOneWidget);
    expect(
      tester.getSemantics(firstRow),
      isSemantics(
        label: 'Untitled section 1',
        isSelected: false,
        hasSelectedState: true,
      ),
    );
    expect(
      tester.getSemantics(secondRow),
      isSemantics(
        label: 'Untitled section 2',
        isSelected: false,
        hasSelectedState: true,
      ),
    );

    await tester.tap(secondRow);
    await tester.pumpAndSettle();

    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);
    expect(scrollable.position.pixels, greaterThan(0));
    final secondTop = tester.getTopLeft(find.text('Second paragraph 0')).dy;
    expect(secondTop, greaterThanOrEqualTo(0));
    expect(secondTop, lessThan(400));
    _expectReadingProgress(tester, _scrollReadingProgress(scrollable));
    _expectCurrentSectionTitle(tester, 'Document', isCurrentSection: false);

    await _openContents(tester);
    expect(firstRow, findsOneWidget);
    expect(secondRow, findsOneWidget);
    expect(
      tester.getSemantics(secondRow),
      isSemantics(
        label: 'Untitled section 2',
        isSelected: false,
        hasSelectedState: true,
      ),
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);
    semantics.dispose();
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'keeps document order and numbers untitled sections among titled '
      'sections', (tester) async {
    final semantics = tester.ensureSemantics();
    final document = _document(
      'doc-mixed',
      title: 'Mixed Notes',
      sections: <DocumentSection>[
        _longSection('sec-overview', 'Overview'),
        _longUntitledSection('sec-intro', 'Intro'),
        _longUntitledSection('sec-notes', 'Notes'),
        _longSection('sec-appendix', 'Appendix'),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-mixed');
    await _settle(tester);

    final colorScheme = Theme.of(
      tester.element(find.byKey(DocumentViewerPage.contentKey)),
    ).colorScheme;
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, 0);
    _expectCurrentSectionTitle(tester, 'Overview');

    await _openContents(tester);

    final overviewRow = find.byKey(
      const ValueKey<String>('document-viewer-contents-item-sec-overview'),
    );
    final introRow = find.byKey(
      const ValueKey<String>('document-viewer-contents-item-sec-intro'),
    );
    final notesRow = find.byKey(
      const ValueKey<String>('document-viewer-contents-item-sec-notes'),
    );
    final appendixRow = find.byKey(
      const ValueKey<String>('document-viewer-contents-item-sec-appendix'),
    );
    for (final row in <Finder>[
      overviewRow,
      introRow,
      notesRow,
      appendixRow,
    ]) {
      expect(row, findsOneWidget);
    }
    expect(find.text('Overview'), findsWidgets);
    expect(find.text('Untitled section 1'), findsOneWidget);
    expect(find.text('Untitled section 2'), findsOneWidget);
    expect(find.text('Appendix'), findsWidgets);
    expect(
      tester.getTopLeft(overviewRow).dy,
      lessThan(tester.getTopLeft(introRow).dy),
    );
    expect(
      tester.getTopLeft(introRow).dy,
      lessThan(tester.getTopLeft(notesRow).dy),
    );
    expect(
      tester.getTopLeft(notesRow).dy,
      lessThan(tester.getTopLeft(appendixRow).dy),
    );
    _expectContentsRow(tester, 'sec-overview', colorScheme, isCurrent: true);
    _expectContentsRow(tester, 'sec-intro', colorScheme, isCurrent: false);
    _expectContentsRow(tester, 'sec-notes', colorScheme, isCurrent: false);
    expect(
      tester.getSemantics(introRow),
      isSemantics(
        label: 'Untitled section 1',
        isSelected: false,
        hasSelectedState: true,
      ),
    );
    expect(
      tester.getSemantics(notesRow),
      isSemantics(
        label: 'Untitled section 2',
        isSelected: false,
        hasSelectedState: true,
      ),
    );

    await tester.tap(notesRow);
    await tester.pumpAndSettle();

    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);
    expect(scrollable.position.pixels, greaterThan(0));
    final notesTop = tester.getTopLeft(find.text('Notes paragraph 0')).dy;
    expect(notesTop, greaterThanOrEqualTo(0));
    expect(notesTop, lessThan(400));
    _expectCurrentSectionTitle(tester, 'Appendix');
    semantics.dispose();
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets('keeps the table of contents when the library is stale', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-a',
          title: 'Field Notes',
          sections: <DocumentSection>[
            DocumentSection(
              id: 'sec-overview',
              title: 'Overview',
              blocks: <DocumentBlock>[
                ParagraphBlock(
                  id: 'block-overview',
                  runs: <TextRun>[TextRun(text: 'Overview body')],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    repository.listError = const DocumentOperationException('offline');
    unawaited(controller.refresh());
    await _settle(tester);
    expect(find.byKey(DocumentLibraryPage.staleBannerKey), findsOneWidget);

    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.searchButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.contentsButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsNothing);
    await _openSearch(tester);
    await _enterSearch(tester, 'OVERVIEW');
    expect(find.text('1 of 1 match'), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.contentKey), findsOneWidget);
    await _closeSearch(tester);
    await _openContents(tester);
    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsOneWidget);
    expect(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-overview'),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(
        const ValueKey<String>('document-viewer-contents-item-sec-overview'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(DocumentViewerPage.contentsSheetKey), findsNothing);
    expect(find.byType(DocumentViewerPage), findsOneWidget);
  });

  testWidgets(
      'searches paragraph text case-insensitively and wraps between matches',
      (tester) async {
    final document = _document(
      'doc-a',
      title: 'Search Notes',
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-intro',
          title: 'Intro',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'p-first',
              runs: <TextRun>[TextRun(text: 'First NEEDLE in intro')],
            ),
          ],
        ),
        _longSection('sec-middle', 'Middle'),
        DocumentSection(
          id: 'sec-end',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'p-last',
              runs: <TextRun>[
                TextRun(text: 'Final '),
                TextRun(text: 'needle'),
                TextRun(text: ' at the end'),
              ],
            ),
          ],
        ),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.searchButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.searchFieldKey), findsNothing);
    expect(find.byType(TextField), findsNothing);

    await _openSearch(tester);
    expect(find.byKey(DocumentViewerPage.searchFieldKey), findsOneWidget);
    expect(find.text('Type to search this document'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.byKey(DocumentViewerPage.searchPreviousButtonKey),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byKey(DocumentViewerPage.searchNextButtonKey),
          )
          .onPressed,
      isNull,
    );

    await _enterSearch(tester, 'NeEdLe');
    expect(find.text('1 of 2 matches'), findsOneWidget);
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    final lastParagraph = find.byKey(
      const ValueKey<String>('document-viewer-paragraph-p-last'),
    );
    expect(tester.getTopLeft(lastParagraph).dy, greaterThan(1200));
    final firstMatchScroll = scrollable.position.pixels;

    await _tapSearchNext(tester);
    expect(find.text('2 of 2 matches'), findsOneWidget);
    expect(scrollable.position.pixels, greaterThan(firstMatchScroll));
    final lastMatchTop = tester.getTopLeft(lastParagraph).dy;
    expect(lastMatchTop, lessThan(1200));
    expect(lastMatchTop, greaterThanOrEqualTo(0));
    expect(tester.getBottomLeft(lastParagraph).dy, lessThanOrEqualTo(1200));

    await _tapSearchNext(tester);
    expect(find.text('1 of 2 matches'), findsOneWidget);
    expect(scrollable.position.pixels, closeTo(firstMatchScroll, 0.5));

    await _tapSearchPrevious(tester);
    expect(find.text('2 of 2 matches'), findsOneWidget);
    expect(scrollable.position.pixels, greaterThan(firstMatchScroll));

    final lastScroll = scrollable.position.pixels;
    await _tapSearchClear(tester);
    expect(find.text('Type to search this document'), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.searchClearButtonKey), findsNothing);
    expect(scrollable.position.pixels, closeTo(lastScroll, 0.5));
    expect(
      tester
          .widget<IconButton>(
            find.byKey(DocumentViewerPage.searchNextButtonKey),
          )
          .onPressed,
      isNull,
    );

    await _closeSearch(tester);
    expect(find.byKey(DocumentViewerPage.searchFieldKey), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byKey(DocumentViewerPage.contentKey), findsOneWidget);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'highlights every occurrence and emphasizes the current occurrence',
      (tester) async {
    final document = _document(
      'doc-highlight',
      title: 'Highlight Notes',
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-highlight',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'p-multi',
              runs: <TextRun>[
                TextRun(text: 'Needle at start, '),
                TextRun(text: 'then NEEDLE again.'),
              ],
            ),
            ParagraphBlock(
              id: 'p-other',
              runs: <TextRun>[TextRun(text: 'Another needle here.')],
            ),
          ],
        ),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlight');
    await _settle(tester);

    expect(_searchHighlightSpans(tester, 'p-multi'), isEmpty);
    expect(_searchHighlightSpans(tester, 'p-other'), isEmpty);

    await _openSearch(tester);
    await _enterSearch(tester, 'NeEdLe');
    expect(find.text('1 of 3 matches'), findsOneWidget);

    final colorScheme = Theme.of(
      tester.element(find.byKey(DocumentViewerPage.contentKey)),
    ).colorScheme;
    var multiSpans = _searchHighlightSpans(tester, 'p-multi');
    expect(
      multiSpans.map((span) => span.text),
      <String>['Needle', 'NEEDLE'],
    );
    _expectCurrentSearchHighlight(multiSpans[0], colorScheme);
    _expectOtherSearchHighlight(multiSpans[1], colorScheme);
    var otherSpans = _searchHighlightSpans(tester, 'p-other');
    expect(otherSpans.map((span) => span.text), <String>['needle']);
    _expectOtherSearchHighlight(otherSpans.single, colorScheme);
    expect(find.text('Needle at start, then NEEDLE again.'), findsOneWidget);
    expect(find.text('Another needle here.'), findsOneWidget);

    await _tapSearchNext(tester);
    expect(find.text('2 of 3 matches'), findsOneWidget);
    multiSpans = _searchHighlightSpans(tester, 'p-multi');
    _expectOtherSearchHighlight(multiSpans[0], colorScheme);
    _expectCurrentSearchHighlight(multiSpans[1], colorScheme);
    otherSpans = _searchHighlightSpans(tester, 'p-other');
    _expectOtherSearchHighlight(otherSpans.single, colorScheme);

    await _tapSearchNext(tester);
    expect(find.text('3 of 3 matches'), findsOneWidget);
    multiSpans = _searchHighlightSpans(tester, 'p-multi');
    for (final span in multiSpans) {
      _expectOtherSearchHighlight(span, colorScheme);
    }
    otherSpans = _searchHighlightSpans(tester, 'p-other');
    _expectCurrentSearchHighlight(otherSpans.single, colorScheme);

    await _tapSearchNext(tester);
    expect(find.text('1 of 3 matches'), findsOneWidget);
    multiSpans = _searchHighlightSpans(tester, 'p-multi');
    _expectCurrentSearchHighlight(multiSpans[0], colorScheme);
    _expectOtherSearchHighlight(multiSpans[1], colorScheme);
    otherSpans = _searchHighlightSpans(tester, 'p-other');
    _expectOtherSearchHighlight(otherSpans.single, colorScheme);

    await _tapSearchPrevious(tester);
    expect(find.text('3 of 3 matches'), findsOneWidget);
    multiSpans = _searchHighlightSpans(tester, 'p-multi');
    for (final span in multiSpans) {
      _expectOtherSearchHighlight(span, colorScheme);
    }
    otherSpans = _searchHighlightSpans(tester, 'p-other');
    _expectCurrentSearchHighlight(otherSpans.single, colorScheme);

    await _tapSearchPrevious(tester);
    expect(find.text('2 of 3 matches'), findsOneWidget);
    multiSpans = _searchHighlightSpans(tester, 'p-multi');
    _expectOtherSearchHighlight(multiSpans[0], colorScheme);
    _expectCurrentSearchHighlight(multiSpans[1], colorScheme);
    otherSpans = _searchHighlightSpans(tester, 'p-other');
    _expectOtherSearchHighlight(otherSpans.single, colorScheme);

    await _tapSearchClear(tester);
    expect(find.text('Type to search this document'), findsOneWidget);
    expect(_searchHighlightSpans(tester, 'p-multi'), isEmpty);
    expect(_searchHighlightSpans(tester, 'p-other'), isEmpty);
    expect(find.byKey(DocumentViewerPage.searchFieldKey), findsOneWidget);
    expect(find.text('Needle at start, then NEEDLE again.'), findsOneWidget);

    await _enterSearch(tester, 'ZEBRA');
    expect(find.text('No matches'), findsOneWidget);
    expect(_searchHighlightSpans(tester, 'p-multi'), isEmpty);
    expect(_searchHighlightSpans(tester, 'p-other'), isEmpty);

    await _enterSearch(tester, 'needle');
    expect(find.text('1 of 3 matches'), findsOneWidget);
    expect(_searchHighlightSpans(tester, 'p-multi'), isNotEmpty);
    expect(_searchHighlightSpans(tester, 'p-other'), isNotEmpty);
    await _closeSearch(tester);
    expect(find.byKey(DocumentViewerPage.searchFieldKey), findsNothing);
    expect(_searchHighlightSpans(tester, 'p-multi'), isEmpty);
    expect(_searchHighlightSpans(tester, 'p-other'), isEmpty);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets(
      'counts occurrences and moves through them with wrap-around scrolling',
      (tester) async {
    final document = _document(
      'doc-occurrences',
      title: 'Occurrence Notes',
      sections: <DocumentSection>[
        DocumentSection(
          id: 'sec-occurrences',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'p-repeat',
              runs: <TextRun>[
                TextRun(text: 'First needle and second NEEDLE.'),
              ],
            ),
            ParagraphBlock(
              id: 'p-next',
              runs: <TextRun>[TextRun(text: 'Third needle nearby.')],
            ),
          ],
        ),
        _longSection('sec-middle', 'Middle'),
        DocumentSection(
          id: 'sec-last',
          blocks: <DocumentBlock>[
            ParagraphBlock(
              id: 'p-final',
              runs: <TextRun>[TextRun(text: 'Final needle at end.')],
            ),
          ],
        ),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-occurrences');
    await _settle(tester);

    await _openSearch(tester);
    await _enterSearch(tester, 'NeEdLe');
    expect(find.text('1 of 4 matches'), findsOneWidget);

    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    final firstScroll = scrollable.position.pixels;

    await _tapSearchNext(tester);
    expect(find.text('2 of 4 matches'), findsOneWidget);
    expect(scrollable.position.pixels, closeTo(firstScroll, 0.5));

    await _tapSearchNext(tester);
    expect(find.text('3 of 4 matches'), findsOneWidget);
    final nextParagraph = find.byKey(
      const ValueKey<String>('document-viewer-paragraph-p-next'),
    );
    expect(tester.getTopLeft(nextParagraph).dy, greaterThanOrEqualTo(0));
    expect(tester.getBottomLeft(nextParagraph).dy, lessThanOrEqualTo(1200));
    final thirdScroll = scrollable.position.pixels;
    expect(thirdScroll, greaterThan(firstScroll));

    await _tapSearchNext(tester);
    expect(find.text('4 of 4 matches'), findsOneWidget);
    final finalParagraph = find.byKey(
      const ValueKey<String>('document-viewer-paragraph-p-final'),
    );
    expect(tester.getTopLeft(finalParagraph).dy, greaterThanOrEqualTo(0));
    expect(tester.getBottomLeft(finalParagraph).dy, lessThanOrEqualTo(1200));
    final fourthScroll = scrollable.position.pixels;
    expect(fourthScroll, greaterThan(thirdScroll));

    await _tapSearchNext(tester);
    expect(find.text('1 of 4 matches'), findsOneWidget);
    expect(scrollable.position.pixels, closeTo(firstScroll, 0.5));

    await _tapSearchPrevious(tester);
    expect(find.text('4 of 4 matches'), findsOneWidget);
    expect(scrollable.position.pixels, closeTo(fourthScroll, 0.5));

    await _tapSearchPrevious(tester);
    expect(find.text('3 of 4 matches'), findsOneWidget);
    expect(scrollable.position.pixels, closeTo(thirdScroll, 0.5));

    final lastScroll = scrollable.position.pixels;
    await _tapSearchClear(tester);
    expect(find.text('Type to search this document'), findsOneWidget);
    expect(scrollable.position.pixels, closeTo(lastScroll, 0.5));
    expect(
      tester
          .widget<IconButton>(
            find.byKey(DocumentViewerPage.searchPreviousButtonKey),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byKey(DocumentViewerPage.searchNextButtonKey),
          )
          .onPressed,
      isNull,
    );
    await _closeSearch(tester);
    expect(find.byKey(DocumentViewerPage.searchFieldKey), findsNothing);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets('shows empty-query and no-match states without changing content',
      (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-a',
          title: 'Quiet Notes',
          bodyRuns: const <String>['Calm paragraph'],
        ),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    await _openSearch(tester);
    expect(find.text('Type to search this document'), findsOneWidget);
    await _enterSearch(tester, '   ');
    expect(find.text('Type to search this document'), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.searchClearButtonKey), findsOneWidget);

    await _enterSearch(tester, 'ZEBRA');
    expect(find.text('No matches'), findsOneWidget);
    expect(_searchHighlightSpans(tester, 'block-doc-a'), isEmpty);
    expect(
      tester
          .widget<IconButton>(
            find.byKey(DocumentViewerPage.searchPreviousButtonKey),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byKey(DocumentViewerPage.searchNextButtonKey),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('Calm paragraph'), findsOneWidget);
    expect(find.text('Quiet Notes'), findsOneWidget);

    await _tapSearchClear(tester);
    expect(find.text('Type to search this document'), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.searchClearButtonKey), findsNothing);
    await _closeSearch(tester);

    expect(find.byKey(DocumentViewerPage.searchFieldKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.contentKey), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets('hides search when the document has no paragraph text', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-empty',
          title: 'Blank Draft',
          source: DocumentSourceType.created,
          sections: <DocumentSection>[
            DocumentSection(
              id: 'section-doc-empty',
              blocks: const <DocumentBlock>[],
            ),
          ],
        ),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-empty');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.searchButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.searchFieldKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.emptyContentKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.contentsButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('renames a document from the viewer and updates the library', (
    tester,
  ) async {
    final document = _document(
      'doc-a',
      title: 'Alpha Draft',
      authors: const <String>['Ada Lovelace'],
      bodyRuns: const <String>['First run ', 'and second run.'],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentRenamer: _documentRenamer(),
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);
    await _openRenameDialog(tester);
    expect(find.widgetWithText(AlertDialog, 'Rename document'), findsOneWidget);
    final titleField = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(RenameDocumentDialog.titleFieldKey),
        matching: find.byType(EditableText),
      ),
    );
    expect(titleField.controller.text, 'Alpha Draft');

    await _submitRename(tester, '  Revised Title  ');

    expect(repository.updateCalls, hasLength(1));
    final updated = repository.updateCalls.single;
    expect(updated.id, 'doc-a');
    expect(updated.metadata.title, 'Revised Title');
    expect(updated.metadata.authors, const <String>['Ada Lovelace']);
    expect(updated.metadata.createdAt, _createdAt);
    expect(updated.metadata.updatedAt, _renamedAt);
    expect(
      updated.sections.single.blocks.single,
      document.sections.single.blocks.single,
    );
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Revised Title',
    );
    expect(
      find.text('Imported · Updated ${_updatedLabel(_renamedAt)}'),
      findsOneWidget,
    );
    expect(find.text('Renamed to "Revised Title"'), findsOneWidget);
    expect(repository.documents.single.metadata.title, 'Revised Title');

    await _tapBack(tester);

    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.text('Revised Title'), findsOneWidget);
    expect(find.text('Alpha Draft'), findsNothing);
    expect(
      find.text('Imported · Updated ${_updatedLabel(_renamedAt)}'),
      findsOneWidget,
    );
  });

  testWidgets('rename prompt rejects a blank title and cancel keeps the title',
      (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Alpha Draft'),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentRenamer: _documentRenamer(),
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);
    await _openRenameDialog(tester);

    await tester.enterText(
      find.byKey(RenameDocumentDialog.titleFieldKey),
      '   ',
    );
    await tester.tap(find.byKey(RenameDocumentDialog.renameButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Enter a title'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(repository.updateCalls, isEmpty);

    await tester.enterText(
      find.byKey(RenameDocumentDialog.titleFieldKey),
      'Draft',
    );
    await tester.tap(find.byKey(RenameDocumentDialog.cancelButtonKey));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(repository.updateCalls, isEmpty);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Alpha Draft',
    );

    await _openRenameDialog(tester);
    await _submitRename(tester, '  Alpha Draft  ');

    expect(repository.updateCalls, isEmpty);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Alpha Draft',
    );
  });

  testWidgets('shows a storage error when rename fails and keeps the title', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Alpha Draft'),
      ],
    )..updateError = const DocumentStorageException('update');
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentRenamer: _documentRenamer(),
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);
    await _openRenameDialog(tester);
    await _submitRename(tester, 'Broken Title');

    expect(repository.updateCalls, hasLength(1));
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Alpha Draft',
    );
    expect(
      find.textContaining("Couldn't save the new title to local storage"),
      findsOneWidget,
    );
    expect(repository.documents.single.metadata.title, 'Alpha Draft');
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);

    await _tapBack(tester);

    expect(find.text('Alpha Draft'), findsOneWidget);
    expect(find.text('Broken Title'), findsNothing);
  });

  testWidgets('disables the rename action until saving finishes', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Alpha Draft'),
      ],
    )..pendingUpdate = Completer<void>();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentRenamer: _documentRenamer(),
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);
    await _openRenameDialog(tester);
    await tester.enterText(
      find.byKey(RenameDocumentDialog.titleFieldKey),
      'Queued Title',
    );
    await tester.tap(find.byKey(RenameDocumentDialog.renameButtonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(repository.updateCalls, hasLength(1));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byKey(DocumentViewerPage.renamingIndicatorKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.searchButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Alpha Draft',
    );
    expect(repository.documents.single.metadata.title, 'Alpha Draft');

    repository.pendingUpdate!.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(DocumentViewerPage.renamingIndicatorKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Queued Title',
    );
    expect(repository.documents.single.metadata.title, 'Queued Title');
    expect(find.text('Renamed to "Queued Title"'), findsOneWidget);
  });

  testWidgets('deletes a document after confirmation and updates the library', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Alpha Draft'),
        _document('doc-b', title: 'Beta Notes'),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsOneWidget);
    await _openDeleteDialog(tester);
    expect(find.byType(DeleteDocumentDialog), findsOneWidget);
    expect(find.text('Delete document?'), findsOneWidget);
    expect(
      find.text(
        'Delete "Alpha Draft" from this device? This can\'t be undone.',
      ),
      findsOneWidget,
    );
    expect(repository.deleteCalls, isEmpty);

    await _confirmDelete(tester);

    expect(find.byType(DeleteDocumentDialog), findsNothing);
    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.byKey(DocumentLibraryPage.listKey), findsOneWidget);
    expect(repository.deleteCalls, <String>['doc-a']);
    expect(
      repository.documents.map((document) => document.id),
      <String>['doc-b'],
    );
    expect(find.text('Alpha Draft'), findsNothing);
    expect(find.text('Beta Notes'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
    expect(find.text('Deleted "Alpha Draft"'), findsOneWidget);
  });

  testWidgets('cancel in the delete dialog keeps the document open', (
    tester,
  ) async {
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
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);
    await _openDeleteDialog(tester);

    expect(find.byType(DeleteDocumentDialog), findsOneWidget);
    expect(
      find.text(
        'Delete "Alpha Draft" from this device? This can\'t be undone.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(DeleteDocumentDialog.cancelButtonKey));
    await tester.pumpAndSettle();

    expect(find.byType(DeleteDocumentDialog), findsNothing);
    expect(find.byType(DocumentViewerPage), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.contentKey), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Alpha Draft',
    );
    expect(repository.deleteCalls, isEmpty);
    expect(repository.documents.single.metadata.title, 'Alpha Draft');
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);

    await _tapBack(tester);

    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.text('Alpha Draft'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
  });

  testWidgets('shows a storage error when delete fails and keeps the document',
      (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Alpha Draft'),
      ],
    )..deleteError = const DocumentStorageException('delete');
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);
    await _openDeleteDialog(tester);
    await _confirmDelete(tester);

    expect(repository.deleteCalls, <String>['doc-a']);
    expect(find.byType(DeleteDocumentDialog), findsNothing);
    expect(find.byType(DocumentViewerPage), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.contentKey), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Alpha Draft',
    );
    expect(
      find.textContaining("Couldn't delete the document from local storage"),
      findsOneWidget,
    );
    expect(repository.documents.single.id, 'doc-a');
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsOneWidget);

    await _tapBack(tester);

    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.text('Alpha Draft'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
  });

  testWidgets(
      'disables viewer actions while deletion is pending and pops on success',
      (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Alpha Draft'),
        _document('doc-b', title: 'Beta Notes'),
      ],
    )..pendingDelete = Completer<void>();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-a');
    await _settle(tester);
    await _openDeleteDialog(tester);
    await tester.tap(find.byKey(DeleteDocumentDialog.deleteButtonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(repository.deleteCalls, <String>['doc-a']);
    expect(find.byType(DeleteDocumentDialog), findsNothing);
    expect(find.byType(DocumentViewerPage), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.deletingIndicatorKey), findsOneWidget);
    expect(find.byKey(DocumentViewerPage.searchButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.deleteButtonKey), findsNothing);
    expect(find.byKey(DocumentViewerPage.renameButtonKey), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(DocumentViewerPage.titleKey)).data,
      'Alpha Draft',
    );
    expect(repository.documents, hasLength(2));

    repository.pendingDelete!.complete();
    await tester.pumpAndSettle();

    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.byKey(DocumentLibraryPage.listKey), findsOneWidget);
    expect(
      repository.documents.map((document) => document.id),
      <String>['doc-b'],
    );
    expect(find.text('Alpha Draft'), findsNothing);
    expect(find.text('Beta Notes'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
    expect(find.text('Deleted "Alpha Draft"'), findsOneWidget);
  });

  testWidgets('creates a new local document from the title prompt', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      newDocumentFactory: _newDocumentFactory(),
    );
    await _settle(tester);
    expect(find.text('No documents yet'), findsOneWidget);

    await _openCreateDialog(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    await _submitTitle(tester, '  Field Notes  ');

    expect(repository.createCalls, hasLength(1));
    final created = repository.createCalls.single;
    expect(created.id, 'doc-created');
    expect(created.metadata.title, 'Field Notes');
    expect(created.metadata.createdAt, _updatedAt);
    expect(created.metadata.updatedAt, _updatedAt);
    expect(created.provenance.source, DocumentSourceType.created);
    expect(created.sections, hasLength(1));
    expect(created.sections.single.blocks, isEmpty);

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byKey(DocumentLibraryPage.emptyViewKey), findsNothing);
    expect(find.byKey(DocumentLibraryPage.listKey), findsOneWidget);
    expect(find.text('Document library'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
    expect(find.text('Field Notes'), findsOneWidget);
    expect(find.text('Created · Updated ${_updatedLabel()}'), findsOneWidget);
    expect(find.text('Created "Field Notes"'), findsOneWidget);
    expect(
      tester
          .widget<FloatingActionButton>(
            find.byKey(DocumentLibraryPage.createButtonKey),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('requires a non-blank title and cancel leaves the library alone',
      (
    tester,
  ) async {
    final repository = _FakeDocumentRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      newDocumentFactory: _newDocumentFactory(),
    );
    await _settle(tester);
    await _openCreateDialog(tester);

    expect(find.widgetWithText(AlertDialog, 'New document'), findsOneWidget);
    await tester.tap(find.byKey(NewDocumentDialog.createButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Enter a title'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(repository.createCalls, isEmpty);

    await tester.enterText(
      find.byKey(NewDocumentDialog.titleFieldKey),
      '  Draft  ',
    );
    await tester.tap(find.byKey(NewDocumentDialog.cancelButtonKey));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(repository.createCalls, isEmpty);
    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.text('Draft'), findsNothing);
  });

  testWidgets('shows a storage error when creation fails and keeps the library',
      (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-a', title: 'Alpha Draft'),
      ],
    )..createError = const DocumentStorageException('create');
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      newDocumentFactory: _newDocumentFactory(),
    );
    await _settle(tester);
    expect(find.text('Alpha Draft'), findsOneWidget);

    await _openCreateDialog(tester);
    await _submitTitle(tester, 'Broken Draft');

    expect(repository.createCalls, hasLength(1));
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.textContaining("Couldn't save the document to local storage"),
      findsOneWidget,
    );
    expect(find.text('Broken Draft'), findsNothing);
    expect(find.text('Alpha Draft'), findsOneWidget);
    expect(find.text('1 document'), findsOneWidget);
    expect(
      tester
          .widget<FloatingActionButton>(
            find.byKey(DocumentLibraryPage.createButtonKey),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('disables creation while saving and adds the document when done',
      (
    tester,
  ) async {
    final repository = _FakeDocumentRepository()
      ..pendingCreate = Completer<void>();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      newDocumentFactory: _newDocumentFactory(id: 'doc-queued'),
    );
    await _settle(tester);

    await _openCreateDialog(tester);
    await _submitTitle(tester, 'Queued Notes');

    expect(repository.createCalls, hasLength(1));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Creating…'), findsOneWidget);
    expect(
      tester
          .widget<FloatingActionButton>(
            find.byKey(DocumentLibraryPage.createButtonKey),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('No documents yet'), findsOneWidget);

    repository.pendingCreate!.complete();
    await _settle(tester);

    expect(find.text('Queued Notes'), findsOneWidget);
    expect(find.text('Creating…'), findsNothing);
    expect(find.text('New document'), findsOneWidget);
    expect(find.text('Created "Queued Notes"'), findsOneWidget);
    expect(
      tester
          .widget<FloatingActionButton>(
            find.byKey(DocumentLibraryPage.createButtonKey),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets(
      'adds and edits a note on a paragraph without changing the document',
      (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final noteRepository = _FakeDocumentNoteRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
      documentNoteEditor: _noteEditor(),
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    expect(noteRepository.readCalls, <String>['doc-notes']);
    expect(find.byTooltip('Add note'), findsOneWidget);
    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-1')),
      findsNothing,
    );

    await _openNoteDialog(tester, 'block-doc-notes');
    expect(find.text('Add note'), findsWidgets);
    expect(find.byKey(DocumentNoteDialog.deleteButtonKey), findsNothing);
    await _submitNote(tester, '  Check this figure  ');

    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-1')),
      findsOneWidget,
    );
    expect(find.text('Check this figure'), findsOneWidget);
    expect(find.text('Note'), findsOneWidget);
    expect(find.text('Note saved'), findsOneWidget);
    expect(find.byTooltip('Edit note'), findsOneWidget);
    expect(
      find.byKey(DocumentViewerPage.noteEditButtonKey('note-1')),
      findsOneWidget,
    );
    expect(find.byTooltip('Add note'), findsOneWidget);
    expect(noteRepository.writeDocumentIds, <String>['doc-notes']);
    final created = noteRepository.writeCalls.single.single;
    expect(created.id, 'note-1');
    expect(created.paragraphId, 'block-doc-notes');
    expect(created.text, 'Check this figure');
    expect(created.createdAt.isUtc, isTrue);
    expect(created.updatedAt, created.createdAt);
    expect(repository.updateCalls, isEmpty);

    await _openEditNoteDialog(tester, 'note-1');
    expect(find.text('Edit note'), findsWidgets);
    expect(find.byKey(DocumentNoteDialog.deleteButtonKey), findsOneWidget);
    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(DocumentNoteDialog.textFieldKey),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.controller.text, 'Check this figure');
    await _submitNote(tester, 'Revised note');

    expect(find.text('Revised note'), findsOneWidget);
    expect(find.text('Check this figure'), findsNothing);
    final edited = noteRepository.writeCalls.last.single;
    expect(edited.id, 'note-1');
    expect(edited.paragraphId, 'block-doc-notes');
    expect(edited.text, 'Revised note');
    expect(edited.createdAt, created.createdAt);
    expect(edited.updatedAt.isBefore(edited.createdAt), isFalse);
    expect(repository.updateCalls, isEmpty);
  });

  testWidgets('rejects a blank note and keeps the document unchanged', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final noteRepository = _FakeDocumentNoteRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    await _openNoteDialog(tester, 'block-doc-notes');
    await _submitNote(tester, '   ');

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Enter a note'), findsOneWidget);
    expect(noteRepository.writeCalls, isEmpty);

    await tester.tap(find.byKey(DocumentNoteDialog.cancelButtonKey));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-1')),
      findsNothing,
    );
    expect(noteRepository.writeCalls, isEmpty);
  });

  testWidgets('deletes a paragraph note from its edit dialog', (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final noteRepository = _FakeDocumentNoteRepository(
      notes: <String, List<DocumentNote>>{
        'doc-notes': <DocumentNote>[
          _note('note-saved', 'block-doc-notes', 'Saved note'),
        ],
      },
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    expect(find.text('Saved note'), findsOneWidget);
    expect(find.byTooltip('Edit note'), findsOneWidget);

    await _openEditNoteDialog(tester, 'note-saved');
    await tester.tap(find.byKey(DocumentNoteDialog.deleteButtonKey));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Saved note'), findsNothing);
    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-saved')),
      findsNothing,
    );
    expect(find.byTooltip('Edit note'), findsNothing);
    expect(find.byTooltip('Add note'), findsOneWidget);
    expect(find.text('Note removed'), findsOneWidget);
    expect(noteRepository.writeCalls.last, isEmpty);
    expect(noteRepository.notes['doc-notes'], isEmpty);
    expect(repository.updateCalls, isEmpty);
  });

  testWidgets('shows a storage error when saving a note fails', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final noteRepository = _FakeDocumentNoteRepository()
      ..writeError = const DocumentStorageException(
        'save notes',
        documentId: 'doc-notes',
      );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    await _openNoteDialog(tester, 'block-doc-notes');
    await _submitNote(tester, 'Will not be saved');

    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.text(
        "Couldn't save the note to local storage. Check storage and try again.",
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-1')),
      findsNothing,
    );
    expect(find.text('Will not be saved'), findsNothing);
    expect(find.byTooltip('Add note'), findsOneWidget);
    expect(noteRepository.writeCalls, hasLength(1));
    expect(noteRepository.notes['doc-notes'], isNull);
  });

  testWidgets('shows a note load error without failing the viewer', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final noteRepository = _FakeDocumentNoteRepository()
      ..readError = const DocumentStorageException(
        'read notes',
        documentId: 'doc-notes',
      );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    expect(find.text('Body of doc-notes'), findsOneWidget);
    expect(find.text("Couldn't load notes for this document."), findsOneWidget);
    expect(find.byTooltip('Add note'), findsOneWidget);
  });

  testWidgets('hides note actions when no note repository is configured', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    expect(find.text('Body of doc-notes'), findsOneWidget);
    expect(
      find.byKey(DocumentViewerPage.noteButtonKey('block-doc-notes')),
      findsNothing,
    );
    expect(find.byTooltip('Add note'), findsNothing);
    expect(find.byKey(DocumentViewerPage.notesButtonKey), findsNothing);
    expect(find.byTooltip('Notes overview'), findsNothing);
  });

  testWidgets('deletes saved notes when the document is deleted', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final noteRepository = _FakeDocumentNoteRepository(
      notes: <String, List<DocumentNote>>{
        'doc-notes': <DocumentNote>[
          _note('note-saved', 'block-doc-notes', 'Saved note'),
        ],
      },
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    await _openDeleteDialog(tester);
    await _confirmDelete(tester);

    expect(noteRepository.deleteCalls, <String>['doc-notes']);
    expect(noteRepository.notes, isEmpty);
    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.text('Deleted "Annotated Notes"'), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
  });

  testWidgets(
      'lists notes in document order and jumps to the selected paragraph',
      (tester) async {
    final document = _document(
      'doc-notes',
      title: 'Annotated Notes',
      sections: <DocumentSection>[
        _longSection('sec-a', 'Alpha'),
        _longSection('sec-b', 'Beta'),
      ],
    );
    final repository = _FakeDocumentRepository(
      documents: <Document>[document],
    );
    final noteRepository = _FakeDocumentNoteRepository(
      notes: <String, List<DocumentNote>>{
        'doc-notes': <DocumentNote>[
          _note('note-beta', 'sec-b-block-5', 'Note on beta'),
          _note('note-alpha', 'sec-a-block-2', 'Note on alpha'),
        ],
      },
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.notesButtonKey), findsOneWidget);
    expect(find.byTooltip('Notes overview'), findsOneWidget);

    await _openNotesOverview(tester);

    final sheet = find.byKey(DocumentViewerPage.notesSheetKey);
    expect(sheet, findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('2 notes'), findsOneWidget);
    final alphaNote = find.descendant(
      of: sheet,
      matching: find.text('Note on alpha'),
    );
    final betaNote = find.descendant(
      of: sheet,
      matching: find.text('Note on beta'),
    );
    expect(alphaNote, findsOneWidget);
    expect(betaNote, findsOneWidget);
    expect(
      tester.getTopLeft(alphaNote).dy,
      lessThan(tester.getTopLeft(betaNote).dy),
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Alpha paragraph 2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Beta paragraph 5')),
      findsOneWidget,
    );
    expect(
      find.byKey(DocumentViewerPage.notesSheetItemKey('note-alpha')),
      findsOneWidget,
    );
    expect(
      find.byKey(DocumentViewerPage.notesSheetItemKey('note-beta')),
      findsOneWidget,
    );
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(DocumentViewerPage.contentKey),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, 0);
    final target = find.byKey(
      const ValueKey<String>('document-viewer-paragraph-sec-b-block-5'),
    );
    final beforeTop = tester.getTopLeft(target).dy;
    expect(beforeTop, greaterThan(1200));

    await tester.tap(
      find.byKey(DocumentViewerPage.notesSheetItemKey('note-beta')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(DocumentViewerPage.notesSheetKey), findsNothing);
    expect(scrollable.position.pixels, greaterThan(0));
    final afterTop = tester.getTopLeft(target).dy;
    expect(afterTop, lessThan(beforeTop));
    expect(afterTop, greaterThanOrEqualTo(0));
    expect(afterTop, lessThan(400));
    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-beta')),
      findsOneWidget,
    );
    expect(repository.updateCalls, isEmpty);
    expect(repository.deleteCalls, isEmpty);
    expect(noteRepository.writeCalls, isEmpty);
  });

  testWidgets('shows the notes overview only while notes exist', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final noteRepository = _FakeDocumentNoteRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
      documentNoteEditor: _noteEditor(),
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    expect(find.byKey(DocumentViewerPage.notesButtonKey), findsNothing);

    await _openNoteDialog(tester, 'block-doc-notes');
    await _submitNote(tester, 'First note');

    expect(find.byKey(DocumentViewerPage.notesButtonKey), findsOneWidget);
    await _openNotesOverview(tester);

    expect(find.text('1 note'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(DocumentViewerPage.notesSheetKey),
        matching: find.text('First note'),
      ),
      findsOneWidget,
    );

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(DocumentViewerPage.notesSheetKey), findsNothing);

    await _openEditNoteDialog(tester, 'note-1');
    await tester.tap(find.byKey(DocumentNoteDialog.deleteButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(DocumentViewerPage.notesButtonKey), findsNothing);
  });

  testWidgets('adds a second note to the same paragraph and keeps both', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final noteRepository = _FakeDocumentNoteRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
      documentNoteEditor: _noteEditor(),
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    await _openNoteDialog(tester, 'block-doc-notes');
    await _submitNote(tester, 'First idea');
    await _openNoteDialog(tester, 'block-doc-notes');
    await _submitNote(tester, 'Second idea');

    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-2')),
      findsOneWidget,
    );
    expect(find.text('First idea'), findsOneWidget);
    expect(find.text('Second idea'), findsOneWidget);
    expect(find.text('Note'), findsNWidgets(2));
    expect(
      find.byKey(DocumentViewerPage.noteEditButtonKey('note-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(DocumentViewerPage.noteEditButtonKey('note-2')),
      findsOneWidget,
    );
    expect(find.byTooltip('Add note'), findsOneWidget);
    final stored = noteRepository.writeCalls.last;
    expect(stored.map((note) => note.id), <String>['note-1', 'note-2']);
    expect(
      stored.map((note) => note.paragraphId),
      <String>['block-doc-notes', 'block-doc-notes'],
    );
    expect(stored.map((note) => note.text), <String>[
      'First idea',
      'Second idea',
    ]);
    expect(repository.updateCalls, isEmpty);

    await _openNotesOverview(tester);
    final sheet = find.byKey(DocumentViewerPage.notesSheetKey);
    expect(find.text('2 notes'), findsOneWidget);
    expect(
      find.byKey(DocumentViewerPage.notesSheetItemKey('note-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(DocumentViewerPage.notesSheetItemKey('note-2')),
      findsOneWidget,
    );
    final first = find.descendant(of: sheet, matching: find.text('First idea'));
    final second = find.descendant(
      of: sheet,
      matching: find.text('Second idea'),
    );
    expect(
      tester.getTopLeft(first).dy,
      lessThan(tester.getTopLeft(second).dy),
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  });

  testWidgets('edits or deletes one of several notes on the same paragraph',
      (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[_document('doc-notes', title: 'Annotated Notes')],
    );
    final noteRepository = _FakeDocumentNoteRepository(
      notes: <String, List<DocumentNote>>{
        'doc-notes': <DocumentNote>[
          _note('note-1', 'block-doc-notes', 'First note'),
          _note('note-2', 'block-doc-notes', 'Second note'),
        ],
      },
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentNoteRepository: noteRepository,
      documentNoteEditor: _noteEditor(ids: <String>['note-3']),
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-notes');
    await _settle(tester);

    expect(find.text('First note'), findsOneWidget);
    expect(find.text('Second note'), findsOneWidget);

    await _openEditNoteDialog(tester, 'note-1');
    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(DocumentNoteDialog.textFieldKey),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.controller.text, 'First note');
    await _submitNote(tester, 'First revised');

    expect(find.text('First revised'), findsOneWidget);
    expect(find.text('First note'), findsNothing);
    expect(find.text('Second note'), findsOneWidget);
    final edited = noteRepository.writeCalls.last;
    expect(edited.map((note) => note.id), <String>['note-1', 'note-2']);
    expect(edited.first.text, 'First revised');
    expect(edited.last, _note('note-2', 'block-doc-notes', 'Second note'));

    await _openEditNoteDialog(tester, 'note-1');
    await tester.tap(find.byKey(DocumentNoteDialog.deleteButtonKey));
    await tester.pumpAndSettle();

    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-1')),
      findsNothing,
    );
    expect(
      find.byKey(DocumentViewerPage.noteCardKey('note-2')),
      findsOneWidget,
    );
    expect(find.text('First revised'), findsNothing);
    expect(find.text('Second note'), findsOneWidget);
    final remaining = noteRepository.writeCalls.last;
    expect(remaining.map((note) => note.id), <String>['note-2']);
    expect(remaining.single, _note('note-2', 'block-doc-notes', 'Second note'));

    await _openNotesOverview(tester);
    expect(find.text('1 note'), findsOneWidget);
    expect(
      find.byKey(DocumentViewerPage.notesSheetItemKey('note-1')),
      findsNothing,
    );
    expect(
      find.byKey(DocumentViewerPage.notesSheetItemKey('note-2')),
      findsOneWidget,
    );
    expect(repository.updateCalls, isEmpty);
  });

  testWidgets(
      'highlights and removes a paragraph highlight without changing the '
      'document', (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-highlights', title: 'Highlighted Notes'),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);

    expect(highlightRepository.readCalls, <String>['doc-highlights']);
    expect(
      find.byKey(DocumentViewerPage.highlightButtonKey('block-doc-highlights')),
      findsOneWidget,
    );
    expect(find.byTooltip('Highlight paragraph'), findsOneWidget);
    expect(
      find.byKey(
        DocumentViewerPage.highlightContainerKey('block-doc-highlights'),
      ),
      findsNothing,
    );

    await tester.tap(
      find.byKey(DocumentViewerPage.highlightButtonKey('block-doc-highlights')),
    );
    await tester.pumpAndSettle();

    final containerFinder = find.byKey(
      DocumentViewerPage.highlightContainerKey('block-doc-highlights'),
    );
    expect(containerFinder, findsOneWidget);
    expect(find.byTooltip('Remove highlight'), findsOneWidget);
    expect(find.text('Paragraph highlighted'), findsOneWidget);
    expect(find.text('Body of doc-highlights'), findsOneWidget);
    expect(highlightRepository.writeDocumentIds, <String>['doc-highlights']);
    expect(
      highlightRepository.writeCalls.single
          .map((highlight) => highlight.paragraphId),
      <String>['block-doc-highlights'],
    );
    final decoration =
        tester.widget<Container>(containerFinder).decoration! as BoxDecoration;
    expect(decoration.color, NexorTheme.light().colorScheme.tertiaryContainer);
    expect(repository.updateCalls, isEmpty);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(DocumentViewerPage.highlightButtonKey('block-doc-highlights')),
    );
    await tester.pumpAndSettle();

    expect(containerFinder, findsNothing);
    expect(find.byTooltip('Highlight paragraph'), findsOneWidget);
    expect(find.text('Highlight removed'), findsOneWidget);
    expect(highlightRepository.writeCalls.last, isEmpty);
    expect(repository.updateCalls, isEmpty);
  });

  testWidgets('loads saved highlights and toggles only the selected paragraph',
      (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-highlights',
          title: 'Highlighted Notes',
          sections: <DocumentSection>[
            DocumentSection(
              id: 'section-highlights',
              blocks: <DocumentBlock>[
                ParagraphBlock(
                  id: 'block-1',
                  runs: <TextRun>[TextRun(text: 'First paragraph')],
                ),
                ParagraphBlock(
                  id: 'block-2',
                  runs: <TextRun>[TextRun(text: 'Second paragraph')],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository(
      highlights: <String, List<DocumentHighlight>>{
        'doc-highlights': <DocumentHighlight>[_highlight('block-1')],
      },
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);

    expect(
      find.byKey(DocumentViewerPage.highlightContainerKey('block-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(DocumentViewerPage.highlightContainerKey('block-2')),
      findsNothing,
    );
    expect(find.byTooltip('Remove highlight'), findsOneWidget);
    expect(find.byTooltip('Highlight paragraph'), findsOneWidget);

    await tester.tap(
      find.byKey(DocumentViewerPage.highlightButtonKey('block-2')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(DocumentViewerPage.highlightContainerKey('block-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(DocumentViewerPage.highlightContainerKey('block-2')),
      findsOneWidget,
    );
    expect(
      highlightRepository.writeCalls.last
          .map((highlight) => highlight.paragraphId),
      <String>['block-1', 'block-2'],
    );

    await tester.tap(
      find.byKey(DocumentViewerPage.highlightButtonKey('block-1')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(DocumentViewerPage.highlightContainerKey('block-1')),
      findsNothing,
    );
    expect(
      find.byKey(DocumentViewerPage.highlightContainerKey('block-2')),
      findsOneWidget,
    );
    expect(
      highlightRepository.writeCalls.last
          .map((highlight) => highlight.paragraphId),
      <String>['block-2'],
    );
    expect(repository.updateCalls, isEmpty);
  });

  testWidgets('shows a storage error when saving a highlight fails', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-highlights', title: 'Highlighted Notes'),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository()
      ..writeError = const DocumentStorageException(
        'save highlights',
        documentId: 'doc-highlights',
      );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);

    await tester.tap(
      find.byKey(DocumentViewerPage.highlightButtonKey('block-doc-highlights')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        "Couldn't save the highlight to local storage. Check storage and try "
        'again.',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        DocumentViewerPage.highlightContainerKey('block-doc-highlights'),
      ),
      findsNothing,
    );
    expect(find.byTooltip('Highlight paragraph'), findsOneWidget);
    expect(highlightRepository.writeCalls, hasLength(1));
    expect(highlightRepository.highlights['doc-highlights'], isNull);
  });

  testWidgets('shows a highlight load error without failing the viewer', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-highlights', title: 'Highlighted Notes'),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository()
      ..readError = const DocumentStorageException(
        'read highlights',
        documentId: 'doc-highlights',
      );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);

    expect(find.text('Body of doc-highlights'), findsOneWidget);
    expect(
      find.text("Couldn't load highlights for this document."),
      findsOneWidget,
    );
    expect(
      find.byKey(DocumentViewerPage.highlightButtonKey('block-doc-highlights')),
      findsOneWidget,
    );
  });

  testWidgets('hides highlight actions when no highlight repository is set', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-highlights', title: 'Highlighted Notes'),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);

    expect(find.text('Body of doc-highlights'), findsOneWidget);
    expect(
      find.byKey(DocumentViewerPage.highlightButtonKey('block-doc-highlights')),
      findsNothing,
    );
    expect(find.byTooltip('Highlight paragraph'), findsNothing);
    expect(
      find.byKey(
        DocumentViewerPage.highlightContainerKey('block-doc-highlights'),
      ),
      findsNothing,
    );
  });

  testWidgets('deletes saved highlights when the document is deleted', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-highlights', title: 'Highlighted Notes'),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository(
      highlights: <String, List<DocumentHighlight>>{
        'doc-highlights': <DocumentHighlight>[
          _highlight('block-doc-highlights'),
        ],
      },
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);

    await _openDeleteDialog(tester);
    await _confirmDelete(tester);

    expect(highlightRepository.deleteCalls, <String>['doc-highlights']);
    expect(highlightRepository.highlights, isEmpty);
    expect(find.byType(DocumentViewerPage), findsNothing);
    expect(find.text('Deleted "Highlighted Notes"'), findsOneWidget);
  });

  testWidgets('highlights and unhighlights the current search match', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-highlights', title: 'Highlighted Notes'),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);
    await _openSearch(tester);
    await _enterSearch(tester, 'doc-highlights');

    final matchButton = find.byKey(DocumentViewerPage.highlightMatchButtonKey);
    expect(matchButton, findsOneWidget);
    expect(find.byTooltip('Highlight match'), findsOneWidget);
    expect(find.text('1 of 1 match'), findsOneWidget);

    await tester.tap(matchButton);
    await tester.pumpAndSettle();

    expect(find.text('Match highlighted'), findsOneWidget);
    expect(find.byTooltip('Remove match highlight'), findsOneWidget);
    expect(highlightRepository.writeCalls, hasLength(1));
    final saved = highlightRepository.writeCalls.single.single;
    expect(saved.paragraphId, 'block-doc-highlights');
    expect(saved.start, 8);
    expect(saved.end, 22);
    expect(saved.isRange, isTrue);
    expect(repository.updateCalls, isEmpty);

    await _closeSearch(tester);

    final colorScheme = NexorTheme.light().colorScheme;
    final spans = _paragraphSpans(tester, 'block-doc-highlights');
    final highlightedSpan = spans.singleWhere(
      (span) => span.style?.backgroundColor != null,
    );
    expect(highlightedSpan.text, 'doc-highlights');
    _expectSavedRangeHighlight(highlightedSpan, colorScheme);
    expect(find.text('Body of doc-highlights'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _openSearch(tester);
    await _enterSearch(tester, 'doc-highlights');
    expect(find.byTooltip('Remove match highlight'), findsOneWidget);
    await tester.tap(matchButton);
    await tester.pumpAndSettle();

    expect(find.text('Match highlight removed'), findsOneWidget);
    expect(find.byTooltip('Highlight match'), findsOneWidget);
    expect(highlightRepository.writeCalls.last, isEmpty);
    expect(repository.updateCalls, isEmpty);

    await _closeSearch(tester);
    final plain = tester.widget<Text>(
      find.byKey(
        const ValueKey<String>(
          'document-viewer-paragraph-block-doc-highlights',
        ),
      ),
    );
    expect(plain.data, 'Body of doc-highlights');
  });

  testWidgets('renders saved range highlights and search matches take priority',
      (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-highlights', title: 'Highlighted Notes'),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository(
      highlights: <String, List<DocumentHighlight>>{
        'doc-highlights': <DocumentHighlight>[
          DocumentHighlight(
            paragraphId: 'block-doc-highlights',
            start: 0,
            end: 9,
          ),
        ],
      },
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);

    final colorScheme = NexorTheme.light().colorScheme;
    final savedSpans = _paragraphSpans(tester, 'block-doc-highlights');
    final saved = savedSpans.singleWhere(
      (span) => span.style?.backgroundColor != null,
    );
    expect(saved.text, 'Body of d');
    _expectSavedRangeHighlight(saved, colorScheme);

    await _openSearch(tester);
    await _enterSearch(tester, 'Body');

    final spans = _paragraphSpans(tester, 'block-doc-highlights');
    final match = spans.singleWhere(
      (span) => span.style?.fontWeight == FontWeight.w600,
    );
    expect(match.text, 'Body');
    _expectCurrentSearchHighlight(match, colorScheme);
    final rangePart = spans.singleWhere((span) => span.text == ' of d');
    _expectSavedRangeHighlight(rangePart, colorScheme);
    expect(
      spans.singleWhere((span) => span.text == 'oc-highlights').style,
      isNull,
    );
    expect(repository.updateCalls, isEmpty);
  });

  testWidgets('shows a storage error when saving a match highlight fails', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-highlights', title: 'Highlighted Notes'),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository()
      ..writeError = const DocumentStorageException(
        'save highlights',
        documentId: 'doc-highlights',
      );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);
    await _openSearch(tester);
    await _enterSearch(tester, 'Body');

    await tester.tap(find.byKey(DocumentViewerPage.highlightMatchButtonKey));
    await tester.pumpAndSettle();

    expect(
      find.text(
        "Couldn't save the highlight to local storage. Check storage and try "
        'again.',
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Highlight match'), findsOneWidget);
    expect(highlightRepository.writeCalls, hasLength(1));
    expect(highlightRepository.highlights['doc-highlights'], isNull);
  });

  testWidgets('hides the match highlight action without a highlight store', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document('doc-highlights', title: 'Highlighted Notes'),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-highlights');
    await _settle(tester);
    await _openSearch(tester);
    await _enterSearch(tester, 'Body');

    expect(find.text('1 of 1 match'), findsOneWidget);
    expect(
      find.byKey(DocumentViewerPage.highlightMatchButtonKey),
      findsNothing,
    );
    expect(find.byTooltip('Highlight match'), findsNothing);
  });

  testWidgets(
      'highlights and removes a text selection highlight from the selection '
      'toolbar', (tester) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-selection',
          title: 'Selection Notes',
          bodyRuns: <String>['Alpha beta gamma'],
        ),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-selection');
    await _settle(tester);

    await _longPressParagraphCharacter(tester, 'block-doc-selection', 7);

    expect(find.text('Highlight selection'), findsOneWidget);
    await tester.tap(find.text('Highlight selection'));
    await tester.pumpAndSettle();

    expect(find.text('Selection highlighted'), findsOneWidget);
    expect(find.text('Highlight selection'), findsNothing);
    expect(highlightRepository.writeCalls, hasLength(1));
    final saved = highlightRepository.writeCalls.single.single;
    expect(saved.paragraphId, 'block-doc-selection');
    expect(saved.start, 6);
    expect(saved.end, 10);
    expect(saved.isRange, isTrue);
    expect(repository.updateCalls, isEmpty);

    final colorScheme = NexorTheme.light().colorScheme;
    final spans = _paragraphSpans(tester, 'block-doc-selection');
    final highlightedSpan = spans.singleWhere(
      (span) => span.style?.backgroundColor != null,
    );
    expect(highlightedSpan.text, 'beta');
    _expectSavedRangeHighlight(highlightedSpan, colorScheme);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _longPressParagraphCharacter(tester, 'block-doc-selection', 7);

    expect(find.text('Remove selection highlight'), findsOneWidget);
    await tester.tap(find.text('Remove selection highlight'));
    await tester.pumpAndSettle();

    expect(find.text('Selection highlight removed'), findsOneWidget);
    expect(highlightRepository.writeCalls.last, isEmpty);
    expect(highlightRepository.highlights['doc-selection'], isEmpty);
    expect(
      find.text('Alpha beta gamma'),
      findsOneWidget,
    );
    expect(_paragraphSpans(tester, 'block-doc-selection'), isEmpty);
    expect(repository.updateCalls, isEmpty);
  });

  testWidgets('trims surrounding whitespace from a selection highlight', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-selection',
          title: 'Selection Notes',
          bodyRuns: <String>['  Alpha beta  '],
        ),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository();
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-selection');
    await _settle(tester);

    await _longPressParagraphCharacter(tester, 'block-doc-selection', 9);
    expect(find.text('Highlight selection'), findsOneWidget);
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    expect(find.text('Highlight selection'), findsOneWidget);
    await tester.tap(find.text('Highlight selection'));
    await tester.pumpAndSettle();

    final saved = highlightRepository.writeCalls.single.single;
    expect(saved.paragraphId, 'block-doc-selection');
    expect(saved.start, 2);
    expect(saved.end, 12);
    expect(saved.isRange, isTrue);
    final highlightedSpan = _paragraphSpans(
      tester,
      'block-doc-selection',
    ).singleWhere((span) => span.style?.backgroundColor != null);
    expect(highlightedSpan.text, 'Alpha beta');
    expect(repository.updateCalls, isEmpty);
  });

  testWidgets('shows a storage error when saving a selection highlight fails', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-selection',
          title: 'Selection Notes',
          bodyRuns: <String>['Alpha beta gamma'],
        ),
      ],
    );
    final highlightRepository = _FakeDocumentHighlightRepository()
      ..writeError = const DocumentStorageException(
        'save highlights',
        documentId: 'doc-selection',
      );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(
      tester,
      controller,
      documentHighlightRepository: highlightRepository,
    );
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-selection');
    await _settle(tester);

    await _longPressParagraphCharacter(tester, 'block-doc-selection', 7);
    await tester.tap(find.text('Highlight selection'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        "Couldn't save the highlight to local storage. Check storage and try "
        'again.',
      ),
      findsOneWidget,
    );
    expect(highlightRepository.writeCalls, hasLength(1));
    expect(highlightRepository.highlights['doc-selection'], isNull);
    expect(_paragraphSpans(tester, 'block-doc-selection'), isEmpty);
    expect(find.text('Alpha beta gamma'), findsOneWidget);
  });

  testWidgets('does not make paragraphs selectable without a highlight store', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository(
      documents: <Document>[
        _document(
          'doc-selection',
          title: 'Selection Notes',
          bodyRuns: <String>['Alpha beta gamma'],
        ),
      ],
    );
    final controller = DocumentLibraryController(repository);
    addTearDown(controller.dispose);

    unawaited(controller.load());
    await _pumpLibrary(tester, controller);
    await _settle(tester);
    await _openDocumentCard(tester, 'doc-selection');
    await _settle(tester);

    expect(find.byType(SelectionArea), findsNothing);
    await tester.longPressAt(
      _paragraphCharacterCenter(tester, 'block-doc-selection', 7),
    );
    await tester.pumpAndSettle();

    expect(find.text('Highlight selection'), findsNothing);
    expect(find.text('Remove selection highlight'), findsNothing);
  });

  group('document content editor (EDITOR-001, EDITOR-005)', () {
    final editedAt = DateTime.utc(2026, 12, 26, 12);

    Document editableDocument({
      String id = 'doc-edit',
      List<DocumentBlock>? blocks,
      bool titled = true,
    }) {
      return _document(
        id,
        title: 'Editable Notes',
        sections: <DocumentSection>[
          DocumentSection(
            id: 'section-$id',
            title: titled ? 'Intro' : null,
            blocks: blocks ??
                <DocumentBlock>[
                  ParagraphBlock(
                    id: 'block-$id',
                    runs: <TextRun>[TextRun(text: 'Original paragraph')],
                  ),
                  ParagraphBlock(
                    id: 'block-$id-2',
                    alignment: ParagraphAlignment.center,
                    runs: <TextRun>[TextRun(text: 'Second paragraph')],
                  ),
                ],
          ),
        ],
      );
    }

    DocumentContentEditor contentEditor({
      DocumentParagraphIdGenerator? idGenerator,
    }) {
      return DocumentContentEditor(
        clock: () => editedAt,
        idGenerator: idGenerator,
      );
    }

    Future<void> openEditor(WidgetTester tester) async {
      await tester.tap(find.byKey(DocumentViewerPage.editContentButtonKey));
      await tester.pumpAndSettle();
      expect(find.byType(DocumentEditorPage), findsOneWidget);
      expect(find.text('Edit document'), findsOneWidget);
    }

    testWidgets('opens the content editor with prefilled text and alignment',
        (tester) async {
      final repository = _FakeDocumentRepository(
        documents: <Document>[editableDocument()],
      );
      final controller = DocumentLibraryController(repository);
      addTearDown(controller.dispose);

      unawaited(controller.load());
      await _pumpLibrary(tester, controller);
      await _settle(tester);
      await _openDocumentCard(tester, 'doc-edit');
      await _settle(tester);

      final firstViewer = tester.widget<Text>(
        find.byKey(
          const ValueKey<String>('document-viewer-paragraph-block-doc-edit'),
        ),
      );
      expect(firstViewer.textAlign, TextAlign.start);
      final secondViewer = tester.widget<Text>(
        find.byKey(
          const ValueKey<String>(
            'document-viewer-paragraph-block-doc-edit-2',
          ),
        ),
      );
      expect(secondViewer.textAlign, TextAlign.center);
      expect(
        find.byKey(DocumentViewerPage.editContentButtonKey),
        findsOneWidget,
      );

      await openEditor(tester);

      final firstField = tester.widget<TextField>(
        find.byKey(DocumentEditorPage.paragraphFieldKey('block-doc-edit')),
      );
      expect(firstField.controller!.text, 'Original paragraph');
      expect(firstField.textAlign, TextAlign.start);
      final secondField = tester.widget<TextField>(
        find.byKey(DocumentEditorPage.paragraphFieldKey('block-doc-edit-2')),
      );
      expect(secondField.controller!.text, 'Second paragraph');
      final secondSelector = tester.widget<SegmentedButton<ParagraphAlignment>>(
        find.byKey(
          DocumentEditorPage.alignmentSelectorKey('block-doc-edit-2'),
        ),
      );
      expect(
        secondSelector.selected,
        <ParagraphAlignment>{ParagraphAlignment.center},
      );
    });

    testWidgets(
        'saves edited paragraph text and alignment and refreshes the viewer',
        (tester) async {
      final repository = _FakeDocumentRepository(
        documents: <Document>[editableDocument()],
      );
      final controller = DocumentLibraryController(repository);
      addTearDown(controller.dispose);

      unawaited(controller.load());
      await _pumpLibrary(
        tester,
        controller,
        documentContentEditor: contentEditor(),
      );
      await _settle(tester);
      await _openDocumentCard(tester, 'doc-edit');
      await _settle(tester);
      await openEditor(tester);

      expect(
        tester
            .widget<IconButton>(find.byKey(DocumentEditorPage.saveButtonKey))
            .onPressed,
        isNull,
      );

      await tester.enterText(
        find.byKey(DocumentEditorPage.paragraphFieldKey('block-doc-edit')),
        'Updated paragraph',
      );
      await tester.pump();
      await tester.tap(
        find.byKey(
          DocumentEditorPage.alignmentOptionKey(
            'block-doc-edit',
            ParagraphAlignment.end,
          ),
        ),
      );
      await tester.pump();

      expect(
        tester
            .widget<IconButton>(find.byKey(DocumentEditorPage.saveButtonKey))
            .onPressed,
        isNotNull,
      );

      await tester.tap(find.byKey(DocumentEditorPage.saveButtonKey));
      await tester.pumpAndSettle();

      expect(repository.updateCalls, hasLength(1));
      final updated = repository.updateCalls.single;
      expect(updated.metadata.updatedAt, editedAt);
      expect(updated.metadata.title, 'Editable Notes');
      final first = updated.sections.single.blocks[0] as ParagraphBlock;
      expect(first.runs, <TextRun>[TextRun(text: 'Updated paragraph')]);
      expect(first.alignment, ParagraphAlignment.end);
      final second = updated.sections.single.blocks[1] as ParagraphBlock;
      expect(second.runs, <TextRun>[TextRun(text: 'Second paragraph')]);
      expect(second.alignment, ParagraphAlignment.center);
      expect(find.text('Changes saved'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(DocumentEditorPage.saveButtonKey))
            .onPressed,
        isNull,
      );

      await _tapBack(tester);
      await tester.pumpAndSettle();

      expect(find.byType(DocumentEditorPage), findsNothing);
      expect(find.byType(DocumentViewerPage), findsOneWidget);
      final refreshed = tester.widget<Text>(
        find.byKey(
          const ValueKey<String>('document-viewer-paragraph-block-doc-edit'),
        ),
      );
      expect(refreshed.data, 'Updated paragraph');
      expect(refreshed.textAlign, TextAlign.end);
    });

    testWidgets('keeps edits and shows a typed message when saving fails',
        (tester) async {
      final repository = _FakeDocumentRepository(
        documents: <Document>[editableDocument()],
      )..updateError = const DocumentStorageException(
          'update',
          documentId: 'doc-edit',
        );
      final controller = DocumentLibraryController(repository);
      addTearDown(controller.dispose);

      unawaited(controller.load());
      await _pumpLibrary(
        tester,
        controller,
        documentContentEditor: contentEditor(),
      );
      await _settle(tester);
      await _openDocumentCard(tester, 'doc-edit');
      await _settle(tester);
      await openEditor(tester);

      await tester.enterText(
        find.byKey(DocumentEditorPage.paragraphFieldKey('block-doc-edit')),
        'Unsaved paragraph',
      );
      await tester.pump();
      await tester.tap(find.byKey(DocumentEditorPage.saveButtonKey));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Couldn't save the changes to local storage. Check storage and try "
          'again.',
        ),
        findsOneWidget,
      );
      expect(find.byType(DocumentEditorPage), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(DocumentEditorPage.paragraphFieldKey('block-doc-edit')),
      );
      expect(field.controller!.text, 'Unsaved paragraph');
      expect(repository.updateCalls, hasLength(1));
      expect(
        tester
            .widget<IconButton>(find.byKey(DocumentEditorPage.saveButtonKey))
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('shows the editor load error and retries', (tester) async {
      final repository = _FakeDocumentRepository(
        documents: <Document>[editableDocument()],
      );
      final controller = DocumentLibraryController(repository);
      addTearDown(controller.dispose);

      unawaited(controller.load());
      await _pumpLibrary(tester, controller);
      await _settle(tester);
      await _openDocumentCard(tester, 'doc-edit');
      await _settle(tester);

      repository.readError = const DocumentStorageException(
        'read',
        documentId: 'doc-edit',
      );
      await openEditor(tester);

      expect(find.byKey(DocumentEditorPage.errorViewKey), findsOneWidget);
      expect(
        find.text(
          'The document could not be read from local storage. The file may be '
          'damaged or unavailable. Try again.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(DocumentEditorPage.saveButtonKey), findsNothing);

      repository.readError = null;
      await tester.tap(find.byKey(DocumentEditorPage.retryButtonKey));
      await tester.pumpAndSettle();

      expect(find.byKey(DocumentEditorPage.contentKey), findsOneWidget);
      expect(
        find.byKey(DocumentEditorPage.paragraphFieldKey('block-doc-edit')),
        findsOneWidget,
      );
    });

    testWidgets(
        'shows an actionable empty editor for documents without paragraphs',
        (tester) async {
      final repository = _FakeDocumentRepository(
        documents: <Document>[
          editableDocument(
            blocks: const <DocumentBlock>[],
            titled: false,
          ),
        ],
      );
      final controller = DocumentLibraryController(repository);
      addTearDown(controller.dispose);

      unawaited(controller.load());
      await _pumpLibrary(tester, controller);
      await _settle(tester);
      await _openDocumentCard(tester, 'doc-edit');
      await _settle(tester);
      await openEditor(tester);

      expect(find.byKey(DocumentEditorPage.emptyContentKey), findsOneWidget);
      expect(find.text('No paragraphs to edit'), findsOneWidget);
      expect(
        find.byKey(
          DocumentEditorPage.addParagraphButtonKey('section-doc-edit'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(DocumentEditorPage.saveButtonKey), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(DocumentEditorPage.saveButtonKey))
            .onPressed,
        isNull,
      );
    });

    testWidgets(
        'shows a section add action when a titled section has no paragraphs',
        (tester) async {
      final repository = _FakeDocumentRepository(
        documents: <Document>[
          editableDocument(blocks: const <DocumentBlock>[]),
        ],
      );
      final controller = DocumentLibraryController(repository);
      addTearDown(controller.dispose);

      unawaited(controller.load());
      await _pumpLibrary(tester, controller);
      await _settle(tester);
      await _openDocumentCard(tester, 'doc-edit');
      await _settle(tester);
      await openEditor(tester);

      expect(find.byKey(DocumentEditorPage.emptyContentKey), findsNothing);
      expect(find.text('Intro'), findsOneWidget);
      expect(
        find.byKey(
          DocumentEditorPage.addParagraphButtonKey('section-doc-edit'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<IconButton>(find.byKey(DocumentEditorPage.saveButtonKey))
            .onPressed,
        isNull,
      );
    });

    testWidgets(
        'adds a paragraph to an empty document and shows it in the viewer',
        (tester) async {
      final repository = _FakeDocumentRepository(
        documents: <Document>[
          editableDocument(
            blocks: const <DocumentBlock>[],
            titled: false,
          ),
        ],
      );
      final controller = DocumentLibraryController(repository);
      addTearDown(controller.dispose);

      unawaited(controller.load());
      await _pumpLibrary(
        tester,
        controller,
        documentContentEditor: contentEditor(
          idGenerator: (_) => 'block-added',
        ),
      );
      await _settle(tester);
      await _openDocumentCard(tester, 'doc-edit');
      await _settle(tester);
      await openEditor(tester);

      final addButton = find.byKey(
        DocumentEditorPage.addParagraphButtonKey('section-doc-edit'),
      );
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await tester.pump();

      expect(find.byKey(DocumentEditorPage.emptyContentKey), findsNothing);
      final field = find.byKey(
        DocumentEditorPage.paragraphFieldKey('block-added'),
      );
      expect(field, findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(DocumentEditorPage.saveButtonKey))
            .onPressed,
        isNotNull,
      );

      await tester.enterText(field, 'Brand new paragraph');
      await tester.pump();
      await tester.tap(find.byKey(DocumentEditorPage.saveButtonKey));
      await tester.pumpAndSettle();

      expect(repository.updateCalls, hasLength(1));
      final updated = repository.updateCalls.single;
      expect(updated.metadata.updatedAt, editedAt);
      expect(updated.sections.single.blocks, hasLength(1));
      final added = updated.sections.single.blocks.single as ParagraphBlock;
      expect(added.id, 'block-added');
      expect(added.runs, <TextRun>[TextRun(text: 'Brand new paragraph')]);
      expect(added.alignment, ParagraphAlignment.start);
      expect(find.text('Changes saved'), findsOneWidget);

      await _tapBack(tester);
      await tester.pumpAndSettle();

      expect(find.byType(DocumentEditorPage), findsNothing);
      expect(find.byType(DocumentViewerPage), findsOneWidget);
      final viewerText = tester.widget<Text>(
        find.byKey(
          const ValueKey<String>('document-viewer-paragraph-block-added'),
        ),
      );
      expect(viewerText.data, 'Brand new paragraph');
    });

    testWidgets('deletes a paragraph and refreshes the viewer after saving',
        (tester) async {
      final repository = _FakeDocumentRepository(
        documents: <Document>[editableDocument()],
      );
      final controller = DocumentLibraryController(repository);
      addTearDown(controller.dispose);

      unawaited(controller.load());
      await _pumpLibrary(
        tester,
        controller,
        documentContentEditor: contentEditor(),
      );
      await _settle(tester);
      await _openDocumentCard(tester, 'doc-edit');
      await _settle(tester);
      await openEditor(tester);

      final deleteButton = find.byKey(
        DocumentEditorPage.deleteParagraphButtonKey('block-doc-edit'),
      );
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pump();

      expect(
        find.byKey(DocumentEditorPage.paragraphFieldKey('block-doc-edit')),
        findsNothing,
      );
      expect(
        find.byKey(DocumentEditorPage.paragraphFieldKey('block-doc-edit-2')),
        findsOneWidget,
      );
      expect(repository.updateCalls, isEmpty);
      expect(
        tester
            .widget<IconButton>(find.byKey(DocumentEditorPage.saveButtonKey))
            .onPressed,
        isNotNull,
      );

      await tester.tap(find.byKey(DocumentEditorPage.saveButtonKey));
      await tester.pumpAndSettle();

      expect(repository.updateCalls, hasLength(1));
      final updated = repository.updateCalls.single;
      expect(updated.metadata.updatedAt, editedAt);
      expect(updated.sections.single.blocks, hasLength(1));
      final remaining = updated.sections.single.blocks.single as ParagraphBlock;
      expect(remaining.id, 'block-doc-edit-2');
      expect(remaining.runs, <TextRun>[TextRun(text: 'Second paragraph')]);
      expect(remaining.alignment, ParagraphAlignment.center);

      await _tapBack(tester);
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey<String>('document-viewer-paragraph-block-doc-edit'),
        ),
        findsNothing,
      );
      final viewerText = tester.widget<Text>(
        find.byKey(
          const ValueKey<String>(
            'document-viewer-paragraph-block-doc-edit-2',
          ),
        ),
      );
      expect(viewerText.data, 'Second paragraph');
    });

    testWidgets(
        'shows the empty editor after deleting the last paragraph and saves '
        'the empty document', (tester) async {
      final repository = _FakeDocumentRepository(
        documents: <Document>[
          editableDocument(
            blocks: <DocumentBlock>[
              ParagraphBlock(
                id: 'block-only',
                runs: <TextRun>[TextRun(text: 'Only paragraph')],
              ),
            ],
            titled: false,
          ),
        ],
      );
      final controller = DocumentLibraryController(repository);
      addTearDown(controller.dispose);

      unawaited(controller.load());
      await _pumpLibrary(
        tester,
        controller,
        documentContentEditor: contentEditor(),
      );
      await _settle(tester);
      await _openDocumentCard(tester, 'doc-edit');
      await _settle(tester);
      await openEditor(tester);

      final deleteButton = find.byKey(
        DocumentEditorPage.deleteParagraphButtonKey('block-only'),
      );
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pump();

      expect(find.byKey(DocumentEditorPage.emptyContentKey), findsOneWidget);
      expect(find.text('No paragraphs to edit'), findsOneWidget);
      expect(
        find.byKey(
          DocumentEditorPage.addParagraphButtonKey('section-doc-edit'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(DocumentEditorPage.saveButtonKey));
      await tester.pumpAndSettle();

      expect(repository.updateCalls, hasLength(1));
      final updated = repository.updateCalls.single;
      expect(updated.metadata.updatedAt, editedAt);
      expect(updated.sections.single.blocks, isEmpty);

      await _tapBack(tester);
      await tester.pumpAndSettle();

      expect(find.byType(DocumentViewerPage), findsOneWidget);
      expect(find.byKey(DocumentViewerPage.emptyContentKey), findsOneWidget);
      expect(find.text('No content yet'), findsOneWidget);
    });
  });
}
