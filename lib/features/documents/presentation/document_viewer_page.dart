import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../design_system/design_system.dart';
import '../application/document_content_editor.dart';
import '../application/document_highlight_editor.dart';
import '../application/document_library_controller.dart';
import '../application/document_note_editor.dart';
import '../application/document_renamer.dart';
import '../domain/document.dart';
import '../domain/document_block.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_highlight.dart';
import '../domain/document_highlight_repository.dart';
import '../domain/document_note.dart';
import '../domain/document_note_repository.dart';
import '../domain/document_page.dart';
import '../domain/document_section.dart';
import '../domain/paragraph_alignment.dart';
import 'delete_document_dialog.dart';
import 'document_editor_page.dart';
import 'document_note_dialog.dart';
import 'document_source_display.dart';
import 'rename_document_dialog.dart';

enum _ViewerStatus { loading, ready, error }

enum _ViewerLayoutMode { fitWidth, fitHeight, custom }

class DocumentViewerPage extends StatefulWidget {
  const DocumentViewerPage({
    super.key,
    required this.controller,
    required this.documentId,
    this.documentRenamer,
    this.documentNoteRepository,
    this.documentNoteEditor,
    this.documentHighlightRepository,
    this.documentContentEditor,
  });

  final DocumentLibraryController controller;
  final String documentId;
  final DocumentRenamer? documentRenamer;
  final DocumentNoteRepository? documentNoteRepository;
  final DocumentNoteEditor? documentNoteEditor;
  final DocumentHighlightRepository? documentHighlightRepository;
  final DocumentContentEditor? documentContentEditor;

  static Key noteButtonKey(String paragraphId) =>
      ValueKey<String>('document-viewer-note-button-$paragraphId');
  static Key noteCardKey(String noteId) =>
      ValueKey<String>('document-viewer-note-$noteId');
  static Key noteEditButtonKey(String noteId) =>
      ValueKey<String>('document-viewer-note-edit-$noteId');
  static const Key notesButtonKey = Key('document-viewer-notes-button');
  static const Key notesSheetKey = Key('document-viewer-notes-sheet');
  static Key notesSheetItemKey(String noteId) =>
      ValueKey<String>('document-viewer-notes-item-$noteId');
  static Key highlightButtonKey(String paragraphId) =>
      ValueKey<String>('document-viewer-highlight-button-$paragraphId');
  static Key highlightContainerKey(String paragraphId) =>
      ValueKey<String>('document-viewer-highlight-$paragraphId');
  static const Key highlightMatchButtonKey = Key(
    'document-viewer-highlight-match-button',
  );

  static const Key loadingViewKey = Key('document-viewer-loading');
  static const Key errorViewKey = Key('document-viewer-error');
  static const Key retryButtonKey = Key('document-viewer-retry-button');
  static const Key contentKey = Key('document-viewer-content');
  static const Key readingProgressKey = Key(
    'document-viewer-reading-progress',
  );
  static const Key titleKey = Key('document-viewer-title');
  static const Key currentSectionTitleKey = Key(
    'document-viewer-current-section-title',
  );
  static const Key metadataKey = Key('document-viewer-metadata');
  static const Key emptyContentKey = Key('document-viewer-empty-content');
  static const Key searchButtonKey = Key('document-viewer-search-button');
  static const Key zoomButtonKey = Key('document-viewer-zoom-button');
  static const Key zoomPercentKey = Key('document-viewer-zoom-percent');
  static const Key zoomInButtonKey = Key('document-viewer-zoom-in');
  static const Key zoomOutButtonKey = Key('document-viewer-zoom-out');
  static const Key fitWidthButtonKey = Key('document-viewer-zoom-fit-width');
  static const Key fitHeightButtonKey = Key('document-viewer-zoom-fit-height');
  static const Key searchFieldKey = Key('document-viewer-search-field');
  static const Key searchClearButtonKey = Key('document-viewer-search-clear');
  static const Key searchPreviousButtonKey =
      Key('document-viewer-search-previous');
  static const Key searchNextButtonKey = Key('document-viewer-search-next');
  static const Key searchStatusKey = Key('document-viewer-search-status');
  static const Key contentsButtonKey = Key('document-viewer-contents-button');
  static const Key contentsSheetKey = Key('document-viewer-contents-sheet');
  static const Key pageNavigationBarKey = Key(
    'document-viewer-page-navigation',
  );
  static const Key pageIndicatorKey = Key('document-viewer-page-indicator');
  static const Key previousPageButtonKey = Key(
    'document-viewer-page-previous',
  );
  static const Key nextPageButtonKey = Key('document-viewer-page-next');
  static const Key renameButtonKey = Key('document-viewer-rename-button');
  static const Key editContentButtonKey = Key(
    'document-viewer-edit-content-button',
  );
  static const Key deleteButtonKey = Key('document-viewer-delete-button');
  static const Key renamingIndicatorKey = Key('document-viewer-renaming');
  static const Key deletingIndicatorKey = Key('document-viewer-deleting');

  @override
  State<DocumentViewerPage> createState() => _DocumentViewerPageState();
}

class _DocumentViewerPageState extends State<DocumentViewerPage> {
  _ViewerStatus _status = _ViewerStatus.loading;
  Document? _document;
  DocumentException? _error;
  int _loadToken = 0;
  int _renameToken = 0;
  int _deleteToken = 0;
  bool _isRenaming = false;
  bool _isDeleting = false;
  bool _isSavingNote = false;
  List<DocumentNote> _notes = const <DocumentNote>[];
  int _noteToken = 0;
  bool _isSavingHighlight = false;
  List<DocumentHighlight> _highlights = const <DocumentHighlight>[];
  int _highlightToken = 0;
  final Map<String, GlobalKey> _sectionKeys = <String, GlobalKey>{};
  final Map<String, GlobalKey> _paragraphKeys = <String, GlobalKey>{};
  final ScrollController _scrollController = ScrollController();
  String? _currentSectionId;
  String? _currentPageId;
  String? _pendingPageId;
  double _readingProgress = 0;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchOpen = false;
  String _searchQuery = '';
  List<_SearchOccurrence> _searchOccurrences = const <_SearchOccurrence>[];
  int _currentMatchIndex = -1;
  double _zoom = _minZoomFactor;
  _ViewerLayoutMode _layoutMode = _ViewerLayoutMode.fitWidth;
  bool _pendingFitHeight = false;
  final GlobalKey _contentColumnKey = GlobalKey();

  static const double _minZoomFactor = 0.5;
  static const double _maxZoomFactor = 2.0;
  static const double _zoomStep = 0.25;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_refreshScrollState);
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant DocumentViewerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.documentId != widget.documentId) {
      _renameToken++;
      _deleteToken++;
      _noteToken++;
      _highlightToken++;
      _isRenaming = false;
      _isDeleting = false;
      _isSavingNote = false;
      _isSavingHighlight = false;
      _notes = const <DocumentNote>[];
      _highlights = const <DocumentHighlight>[];
      _searchController.clear();
      _searchFocusNode.unfocus();
      _isSearchOpen = false;
      _searchQuery = '';
      _searchOccurrences = const <_SearchOccurrence>[];
      _currentMatchIndex = -1;
      _resetZoom();
      _document = null;
      _sectionKeys.clear();
      _paragraphKeys.clear();
      _currentSectionId = null;
      _currentPageId = null;
      _pendingPageId = null;
      _readingProgress = 0;
      _error = null;
      _status = _ViewerStatus.loading;
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _loadToken++;
    _renameToken++;
    _deleteToken++;
    _noteToken++;
    _highlightToken++;
    _scrollController
      ..removeListener(_refreshScrollState)
      ..dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final token = ++_loadToken;
    final document = await widget.controller.loadDocument(widget.documentId);
    if (!mounted || token != _loadToken) {
      return;
    }
    setState(() {
      _currentSectionId = null;
      _currentPageId = null;
      _pendingPageId = null;
      _readingProgress = 0;
      _resetZoom();
      if (document == null) {
        _error = widget.controller.operationError;
        _status = _ViewerStatus.error;
      } else {
        _document = document;
        _sectionKeys
          ..clear()
          ..addEntries(<MapEntry<String, GlobalKey>>[
            for (final section in _visibleSections(document.sections))
              MapEntry<String, GlobalKey>(section.id, GlobalKey()),
          ]);
        _paragraphKeys
          ..clear()
          ..addEntries(<MapEntry<String, GlobalKey>>[
            for (final paragraph in _visibleParagraphs(document.sections))
              MapEntry<String, GlobalKey>(paragraph.id, GlobalKey()),
          ]);
        _error = null;
        _status = _ViewerStatus.ready;
      }
    });
    if (document != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _refreshScrollState();
      });
      if (widget.documentNoteRepository != null) {
        await _loadNotes(document.id, token);
      }
      if (widget.documentHighlightRepository != null) {
        await _loadHighlights(document.id, token);
      }
    }
  }

  Future<void> _loadNotes(String documentId, int loadToken) async {
    final repository = widget.documentNoteRepository;
    if (repository == null) {
      return;
    }
    final List<DocumentNote> stored;
    try {
      stored = await repository.read(documentId);
    } on Object {
      if (!mounted || loadToken != _loadToken) {
        return;
      }
      _showMessage("Couldn't load notes for this document.");
      return;
    }
    if (!mounted || loadToken != _loadToken || _document?.id != documentId) {
      return;
    }
    setState(() {
      _notes = stored;
    });
  }

  Future<void> _loadHighlights(String documentId, int loadToken) async {
    final repository = widget.documentHighlightRepository;
    if (repository == null) {
      return;
    }
    final List<DocumentHighlight> stored;
    try {
      stored = await repository.read(documentId);
    } on Object {
      if (!mounted || loadToken != _loadToken) {
        return;
      }
      _showMessage("Couldn't load highlights for this document.");
      return;
    }
    if (!mounted || loadToken != _loadToken || _document?.id != documentId) {
      return;
    }
    setState(() {
      _highlights = stored;
    });
  }

  void _retry() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    _noteToken++;
    _highlightToken++;
    setState(() {
      _isSearchOpen = false;
      _isSavingNote = false;
      _isSavingHighlight = false;
      _notes = const <DocumentNote>[];
      _highlights = const <DocumentHighlight>[];
      _searchQuery = '';
      _searchOccurrences = const <_SearchOccurrence>[];
      _currentMatchIndex = -1;
      _resetZoom();
      _paragraphKeys.clear();
      _currentSectionId = null;
      _currentPageId = null;
      _pendingPageId = null;
      _readingProgress = 0;
      _error = null;
      _status = _ViewerStatus.loading;
    });
    unawaited(_load());
  }

  Future<void> _editContent() async {
    final document = _document;
    if (document == null ||
        _status != _ViewerStatus.ready ||
        _isRenaming ||
        _isDeleting ||
        _isSavingNote ||
        _isSavingHighlight) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DocumentEditorPage(
          controller: widget.controller,
          documentId: document.id,
          contentEditor: widget.documentContentEditor,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    unawaited(_load());
  }

  Future<void> _rename() async {
    final document = _document;
    if (document == null ||
        _status != _ViewerStatus.ready ||
        _isRenaming ||
        _isDeleting ||
        widget.controller.status != DocumentLibraryStatus.ready) {
      return;
    }

    final title = await showRenameDocumentDialog(
      context,
      initialTitle: document.metadata.title,
    );
    if (!mounted || title == null) {
      return;
    }
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty || normalizedTitle == document.metadata.title) {
      return;
    }

    final Document renamed;
    try {
      renamed = (widget.documentRenamer ?? DocumentRenamer()).rename(
        document,
        title: normalizedTitle,
      );
    } on DocumentException catch (error) {
      _showMessage(_describeRenameError(error));
      return;
    }

    final token = ++_renameToken;
    setState(() => _isRenaming = true);
    final saved = await widget.controller.save(renamed);
    if (!mounted || token != _renameToken) {
      return;
    }
    setState(() {
      _isRenaming = false;
      if (saved) {
        _document = renamed;
      }
    });
    if (saved) {
      _showMessage('Renamed to "${renamed.metadata.title}"');
    } else {
      _showMessage(_describeRenameError(widget.controller.operationError));
    }
  }

  Future<void> _delete() async {
    final document = _document;
    if (document == null ||
        _status != _ViewerStatus.ready ||
        _isRenaming ||
        _isDeleting ||
        widget.controller.status != DocumentLibraryStatus.ready) {
      return;
    }

    final confirmed = await showDeleteDocumentDialog(
      context,
      documentTitle: document.metadata.title,
    );
    if (!mounted || !confirmed) {
      return;
    }
    if (_document != document ||
        _status != _ViewerStatus.ready ||
        _isRenaming ||
        _isDeleting ||
        widget.controller.status != DocumentLibraryStatus.ready) {
      return;
    }

    final messenger = ScaffoldMessenger.maybeOf(context);
    final token = ++_deleteToken;
    setState(() => _isDeleting = true);
    final deleted = await widget.controller.delete(document.id);
    if (!mounted || token != _deleteToken) {
      return;
    }
    setState(() => _isDeleting = false);
    if (deleted) {
      final noteRepository = widget.documentNoteRepository;
      final highlightRepository = widget.documentHighlightRepository;
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(content: Text('Deleted "${document.metadata.title}"')),
      );
      if (noteRepository != null) {
        try {
          await noteRepository.delete(document.id);
        } on Object {
          messenger?.showSnackBar(
            const SnackBar(
              content: Text(
                "Couldn't remove notes for the deleted document from local "
                'storage.',
              ),
            ),
          );
        }
      }
      if (highlightRepository != null) {
        try {
          await highlightRepository.delete(document.id);
        } on Object {
          messenger?.showSnackBar(
            const SnackBar(
              content: Text(
                "Couldn't remove highlights for the deleted document from "
                'local storage.',
              ),
            ),
          );
        }
      }
    } else {
      _showMessage(_describeDeleteError(widget.controller.operationError));
    }
  }

  Future<void> _addNote(ParagraphBlock paragraph) async {
    final document = _document;
    final noteRepository = widget.documentNoteRepository;
    if (document == null ||
        noteRepository == null ||
        _status != _ViewerStatus.ready ||
        _isSavingNote ||
        _isRenaming ||
        _isDeleting) {
      return;
    }

    final result = await showDocumentNoteDialog(
      context,
      initialText: '',
      hasNote: false,
    );
    if (!mounted || result is! SaveDocumentNoteResult) {
      return;
    }

    final editor = widget.documentNoteEditor ?? DocumentNoteEditor();
    final List<DocumentNote> updated;
    try {
      updated = editor.add(
        _notes,
        paragraphId: paragraph.id,
        text: result.text,
      );
    } on DocumentException catch (error) {
      _showMessage(_describeNoteError(error));
      return;
    }
    await _saveNotes(document, updated, successMessage: 'Note saved');
  }

  Future<void> _editNote(DocumentNote note) async {
    final document = _document;
    final noteRepository = widget.documentNoteRepository;
    if (document == null ||
        noteRepository == null ||
        _status != _ViewerStatus.ready ||
        _isSavingNote ||
        _isRenaming ||
        _isDeleting) {
      return;
    }

    final result = await showDocumentNoteDialog(
      context,
      initialText: note.text,
      hasNote: true,
    );
    if (!mounted || result == null) {
      return;
    }

    final editor = widget.documentNoteEditor ?? DocumentNoteEditor();
    final List<DocumentNote> updated;
    try {
      updated = switch (result) {
        SaveDocumentNoteResult(:final text) => editor.update(
            _notes,
            noteId: note.id,
            text: text,
          ),
        DeleteDocumentNoteResult() => editor.remove(
            _notes,
            noteId: note.id,
          ),
      };
    } on DocumentException catch (error) {
      _showMessage(_describeNoteError(error));
      return;
    }
    await _saveNotes(
      document,
      updated,
      successMessage:
          result is DeleteDocumentNoteResult ? 'Note removed' : 'Note saved',
    );
  }

  Future<void> _saveNotes(
    Document document,
    List<DocumentNote> updated, {
    required String successMessage,
  }) async {
    final noteRepository = widget.documentNoteRepository;
    if (noteRepository == null) {
      return;
    }
    final token = ++_noteToken;
    setState(() => _isSavingNote = true);
    try {
      await noteRepository.write(document.id, updated);
    } on Object catch (error) {
      if (!mounted || token != _noteToken) {
        return;
      }
      setState(() => _isSavingNote = false);
      _showMessage(
        _describeNoteError(error is DocumentException ? error : null),
      );
      return;
    }
    if (!mounted || token != _noteToken) {
      return;
    }
    setState(() {
      _isSavingNote = false;
      _notes = updated;
    });
    _showMessage(successMessage);
  }

  Future<void> _toggleHighlight(ParagraphBlock paragraph) async {
    final document = _document;
    final highlightRepository = widget.documentHighlightRepository;
    if (document == null ||
        highlightRepository == null ||
        _status != _ViewerStatus.ready ||
        _isSavingHighlight ||
        _isRenaming ||
        _isDeleting) {
      return;
    }

    const editor = DocumentHighlightEditor();
    final wasHighlighted = editor.contains(_highlights, paragraph.id);
    final List<DocumentHighlight> updated;
    try {
      updated = editor.toggle(_highlights, paragraphId: paragraph.id);
    } on DocumentException catch (error) {
      _showMessage(_describeHighlightError(error));
      return;
    }
    await _saveHighlights(
      document,
      updated,
      successMessage:
          wasHighlighted ? 'Highlight removed' : 'Paragraph highlighted',
    );
  }

  Future<void> _saveHighlights(
    Document document,
    List<DocumentHighlight> updated, {
    required String successMessage,
  }) async {
    final highlightRepository = widget.documentHighlightRepository;
    if (highlightRepository == null) {
      return;
    }
    final token = ++_highlightToken;
    setState(() => _isSavingHighlight = true);
    try {
      await highlightRepository.write(document.id, updated);
    } on Object catch (error) {
      if (!mounted || token != _highlightToken) {
        return;
      }
      setState(() => _isSavingHighlight = false);
      _showMessage(
        _describeHighlightError(error is DocumentException ? error : null),
      );
      return;
    }
    if (!mounted || token != _highlightToken) {
      return;
    }
    setState(() {
      _isSavingHighlight = false;
      _highlights = updated;
    });
    _showMessage(successMessage);
  }

  bool get _currentMatchIsHighlighted {
    final occurrence = _currentSearchOccurrence;
    if (occurrence == null) {
      return false;
    }
    return const DocumentHighlightEditor().containsRange(
      _highlights,
      paragraphId: occurrence.paragraphId,
      start: occurrence.start,
      end: occurrence.end,
    );
  }

  Map<String, List<DocumentHighlight>> get _rangeHighlightsByParagraph {
    final result = <String, List<DocumentHighlight>>{};
    for (final highlight in _highlights) {
      if (highlight.isRange) {
        (result[highlight.paragraphId] ??= <DocumentHighlight>[]).add(
          highlight,
        );
      }
    }
    return result;
  }

  Future<void> _toggleMatchHighlight() async {
    final document = _document;
    final occurrence = _currentSearchOccurrence;
    final highlightRepository = widget.documentHighlightRepository;
    if (document == null ||
        occurrence == null ||
        highlightRepository == null ||
        _status != _ViewerStatus.ready ||
        _isSavingHighlight ||
        _isRenaming ||
        _isDeleting) {
      return;
    }

    const editor = DocumentHighlightEditor();
    final wasHighlighted = editor.containsRange(
      _highlights,
      paragraphId: occurrence.paragraphId,
      start: occurrence.start,
      end: occurrence.end,
    );
    final List<DocumentHighlight> updated;
    try {
      updated = editor.toggleRange(
        _highlights,
        paragraphId: occurrence.paragraphId,
        start: occurrence.start,
        end: occurrence.end,
      );
    } on DocumentException catch (error) {
      _showMessage(_describeHighlightError(error));
      return;
    }
    await _saveHighlights(
      document,
      updated,
      successMessage:
          wasHighlighted ? 'Match highlight removed' : 'Match highlighted',
    );
  }

  Future<void> _toggleRangeHighlight(
    ParagraphBlock paragraph, {
    required int start,
    required int end,
  }) async {
    final document = _document;
    final highlightRepository = widget.documentHighlightRepository;
    if (document == null ||
        highlightRepository == null ||
        _status != _ViewerStatus.ready ||
        _isSavingHighlight ||
        _isRenaming ||
        _isDeleting) {
      return;
    }

    const editor = DocumentHighlightEditor();
    final wasHighlighted = editor.containsRange(
      _highlights,
      paragraphId: paragraph.id,
      start: start,
      end: end,
    );
    final List<DocumentHighlight> updated;
    try {
      updated = editor.toggleRange(
        _highlights,
        paragraphId: paragraph.id,
        start: start,
        end: end,
      );
    } on DocumentException catch (error) {
      _showMessage(_describeHighlightError(error));
      return;
    }
    await _saveHighlights(
      document,
      updated,
      successMessage: wasHighlighted
          ? 'Selection highlight removed'
          : 'Selection highlighted',
    );
  }

  Future<void> _openContents() async {
    final document = _document;
    if (document == null || _status != _ViewerStatus.ready) {
      return;
    }
    final sections = _visibleSections(document.sections);
    if (sections.isEmpty) {
      return;
    }

    final currentSectionId = _computeCurrentSectionId();
    if (currentSectionId != _currentSectionId) {
      setState(() => _currentSectionId = currentSectionId);
    }

    final selectedId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => _SectionContentsSheet(
        sections: sections,
        currentSectionId: currentSectionId,
      ),
    );
    if (!mounted || selectedId == null) {
      return;
    }
    final sectionContext = _sectionKeys[selectedId]?.currentContext;
    if (sectionContext == null || !sectionContext.mounted) {
      return;
    }
    await Scrollable.ensureVisible(
      sectionContext,
      duration: NexorMotion.medium,
      curve: NexorMotion.standard,
      alignment: 0,
    );
    _refreshScrollState();
  }

  List<_NoteOverviewEntry> _noteEntries() {
    final document = _document;
    if (document == null || _status != _ViewerStatus.ready) {
      return const <_NoteOverviewEntry>[];
    }
    return _noteOverviewEntries(document, _notes);
  }

  Future<void> _openNotes() async {
    final entries = _noteEntries();
    if (entries.isEmpty || _isSavingNote) {
      return;
    }

    final selectedId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => _NotesOverviewSheet(entries: entries),
    );
    if (!mounted || selectedId == null) {
      return;
    }
    final paragraphContext = _paragraphKeys[selectedId]?.currentContext;
    if (paragraphContext == null || !paragraphContext.mounted) {
      return;
    }
    await Scrollable.ensureVisible(
      paragraphContext,
      duration: NexorMotion.medium,
      curve: NexorMotion.standard,
      alignment: 0,
    );
    _refreshScrollState();
  }

  Future<void> _jumpToPage(_ViewerPageTarget target) async {
    if (_status != _ViewerStatus.ready || _document == null) {
      return;
    }
    final paragraphContext =
        _paragraphKeys[target.firstParagraphId]?.currentContext;
    if (paragraphContext == null || !paragraphContext.mounted) {
      return;
    }
    setState(() {
      _pendingPageId = target.page.id;
      _currentPageId = target.page.id;
    });
    try {
      await Scrollable.ensureVisible(
        paragraphContext,
        duration: NexorMotion.medium,
        curve: NexorMotion.standard,
        alignment: 0,
      );
    } finally {
      if (mounted && _pendingPageId == target.page.id) {
        setState(() => _pendingPageId = null);
      }
    }
  }

  int _currentPageIndex(List<_ViewerPageTarget> targets) {
    final currentPageId = _currentPageId;
    if (currentPageId == null) {
      return 0;
    }
    final index = targets.indexWhere(
      (target) => target.page.id == currentPageId,
    );
    return index < 0 ? 0 : index;
  }

  String? _computeCurrentPageId(List<_ViewerPageTarget> targets) {
    final pendingPageId = _pendingPageId;
    if (pendingPageId != null) {
      return pendingPageId;
    }
    if (_status != _ViewerStatus.ready ||
        targets.isEmpty ||
        !_scrollController.hasClients) {
      return null;
    }
    final anchors = <String, GlobalKey>{};
    for (final target in targets) {
      final key = _paragraphKeys[target.firstParagraphId];
      if (key != null) {
        anchors[target.page.id] = key;
      }
    }
    return _nearestAnchorId(anchors) ?? targets.first.page.id;
  }

  String? _computeCurrentSectionId() {
    final document = _document;
    if (document == null || !_scrollController.hasClients) {
      return null;
    }
    final sections = _titledSections(document.sections);
    if (sections.isEmpty) {
      return null;
    }
    final anchors = <String, GlobalKey>{};
    for (final section in sections) {
      final key = _sectionKeys[section.id];
      if (key != null) {
        anchors[section.id] = key;
      }
    }
    return _nearestAnchorId(anchors) ?? sections.first.id;
  }

  String? _nearestAnchorId(Map<String, GlobalKey> anchors) {
    final position = _scrollController.position;
    String? currentId;
    double? nearestDistance;
    for (final entry in anchors.entries) {
      final anchorContext = entry.value.currentContext;
      if (anchorContext == null || !anchorContext.mounted) {
        continue;
      }
      final renderObject = anchorContext.findRenderObject();
      if (renderObject is! RenderBox ||
          !renderObject.attached ||
          !renderObject.hasSize) {
        continue;
      }
      final viewport = RenderAbstractViewport.maybeOf(renderObject);
      if (viewport == null) {
        continue;
      }
      final anchorTop = viewport.getOffsetToReveal(renderObject, 0.0).offset -
          position.pixels;
      final distance = anchorTop.abs();
      if (nearestDistance == null || distance <= nearestDistance) {
        nearestDistance = distance;
        currentId = entry.key;
      }
    }
    return currentId;
  }

  double _computeReadingProgress() {
    if (_status != _ViewerStatus.ready ||
        _document == null ||
        !_scrollController.hasClients) {
      return 0;
    }
    final position = _scrollController.position;
    if (!position.hasContentDimensions || !position.hasViewportDimension) {
      return 0;
    }
    final maxScrollExtent = position.maxScrollExtent;
    if (maxScrollExtent <= 0) {
      return 1;
    }
    return (position.pixels / maxScrollExtent).clamp(0.0, 1.0).toDouble();
  }

  void _refreshScrollState() {
    if (!mounted) {
      return;
    }
    final document = _document;
    final pageTargets = document == null || _status != _ViewerStatus.ready
        ? const <_ViewerPageTarget>[]
        : _viewerPageTargets(document);
    final currentPageId = _computeCurrentPageId(pageTargets);
    final currentSectionId = _computeCurrentSectionId();
    final readingProgress = _computeReadingProgress();
    if (currentPageId != _currentPageId ||
        currentSectionId != _currentSectionId ||
        readingProgress != _readingProgress) {
      setState(() {
        _currentPageId = currentPageId;
        _currentSectionId = currentSectionId;
        _readingProgress = readingProgress;
      });
    }
  }

  void _toggleSearch() {
    if (_isSearchOpen) {
      _closeSearch();
      return;
    }
    if (_document == null || _status != _ViewerStatus.ready) {
      return;
    }
    setState(() => _isSearchOpen = true);
    _refreshScrollStateAfterLayout();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isSearchOpen) {
        _searchFocusNode.requestFocus();
      }
    });
  }

  void _closeSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    setState(() {
      _isSearchOpen = false;
      _searchQuery = '';
      _searchOccurrences = const <_SearchOccurrence>[];
      _currentMatchIndex = -1;
    });
    _refreshScrollStateAfterLayout();
  }

  String? get _currentSectionTitle {
    final document = _document;
    if (document == null || _status != _ViewerStatus.ready) {
      return null;
    }
    final sections = _titledSections(document.sections);
    if (sections.isEmpty) {
      return null;
    }
    final currentSectionId = _currentSectionId;
    if (currentSectionId != null) {
      for (final section in sections) {
        if (section.id == currentSectionId) {
          return section.title;
        }
      }
    }
    return sections.first.title;
  }

  void _refreshScrollStateAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshScrollState();
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.requestFocus();
    setState(() {
      _searchQuery = '';
      _searchOccurrences = const <_SearchOccurrence>[];
      _currentMatchIndex = -1;
    });
  }

  void _onSearchChanged(String value) {
    final document = _document;
    final query = value.trim();
    if (document == null || query.isEmpty) {
      setState(() {
        _searchQuery = '';
        _searchOccurrences = const <_SearchOccurrence>[];
        _currentMatchIndex = -1;
      });
      return;
    }

    final occurrences = _findSearchOccurrences(document, query);
    setState(() {
      _searchQuery = query;
      _searchOccurrences = occurrences;
      _currentMatchIndex = occurrences.isEmpty ? -1 : 0;
    });
    if (occurrences.isNotEmpty) {
      _scrollToSearchMatch(occurrences.first.paragraphId);
    }
  }

  void _moveSearchMatch(int delta) {
    final count = _searchOccurrences.length;
    if (count == 0) {
      return;
    }
    final current = _currentMatchIndex < 0 ? 0 : _currentMatchIndex;
    final next = (current + delta + count) % count;
    setState(() => _currentMatchIndex = next);
    _scrollToSearchMatch(_searchOccurrences[next].paragraphId);
  }

  void _scrollToSearchMatch(String paragraphId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final paragraphContext = _paragraphKeys[paragraphId]?.currentContext;
      if (paragraphContext == null || !paragraphContext.mounted) {
        return;
      }
      unawaited(
        Scrollable.ensureVisible(
          paragraphContext,
          duration: NexorMotion.fast,
          curve: NexorMotion.standard,
          alignment: 0,
        ),
      );
    });
  }

  _SearchOccurrence? get _currentSearchOccurrence {
    if (_currentMatchIndex < 0 ||
        _currentMatchIndex >= _searchOccurrences.length) {
      return null;
    }
    return _searchOccurrences[_currentMatchIndex];
  }

  String get _searchStatusText {
    if (_searchQuery.isEmpty) {
      return 'Type to search this document';
    }
    if (_searchOccurrences.isEmpty) {
      return 'No matches';
    }
    final total = _searchOccurrences.length;
    final current = _currentMatchIndex + 1;
    return '$current of $total ${total == 1 ? 'match' : 'matches'}';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _resetZoom() {
    _zoom = 1.0;
    _layoutMode = _ViewerLayoutMode.fitWidth;
    _pendingFitHeight = false;
  }

  int get _zoomPercent => (_zoom * 100).round();

  void _zoomIn() {
    if (_zoom >= _maxZoomFactor) {
      return;
    }
    final next =
        (_zoom + _zoomStep).clamp(_minZoomFactor, _maxZoomFactor).toDouble();
    setState(() {
      _zoom = next;
      _layoutMode = _ViewerLayoutMode.custom;
    });
    _refreshScrollStateAfterLayout();
  }

  void _zoomOut() {
    if (_zoom <= _minZoomFactor) {
      return;
    }
    final next =
        (_zoom - _zoomStep).clamp(_minZoomFactor, _maxZoomFactor).toDouble();
    setState(() {
      _zoom = next;
      _layoutMode = _ViewerLayoutMode.custom;
    });
    _refreshScrollStateAfterLayout();
  }

  void _fitToWidth() {
    if (_zoom == 1.0 && _layoutMode == _ViewerLayoutMode.fitWidth) {
      return;
    }
    setState(() {
      _resetZoom();
    });
    _refreshScrollStateAfterLayout();
  }

  void _fitToHeight() {
    if (_status != _ViewerStatus.ready ||
        _document == null ||
        !_scrollController.hasClients) {
      return;
    }
    setState(() {
      _zoom = 1.0;
      _layoutMode = _ViewerLayoutMode.fitHeight;
      _pendingFitHeight = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyFitToHeight());
  }

  void _applyFitToHeight() {
    if (!mounted || !_pendingFitHeight) {
      return;
    }
    _pendingFitHeight = false;
    final columnContext = _contentColumnKey.currentContext;
    if (columnContext == null ||
        !columnContext.mounted ||
        !_scrollController.hasClients) {
      return;
    }
    final renderObject = columnContext.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      return;
    }
    final viewportHeight = _scrollController.position.viewportDimension;
    final contentHeight =
        renderObject.size.height + NexorSpacing.xl + NexorSpacing.huge;
    if (viewportHeight <= 0 || contentHeight <= 0) {
      return;
    }
    final fit =
        (viewportHeight / contentHeight).clamp(_minZoomFactor, 1.0).toDouble();
    _pendingFitHeight = false;
    if (fit == _zoom) {
      _refreshScrollStateAfterLayout();
      return;
    }
    setState(() => _zoom = fit);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _settleFitToHeight(4);
    });
  }

  void _settleFitToHeight(int remaining) {
    if (!mounted ||
        _layoutMode != _ViewerLayoutMode.fitHeight ||
        !_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (!position.hasContentDimensions || !position.hasViewportDimension) {
      return;
    }
    final overflow = position.maxScrollExtent;
    if (overflow <= 0.5 || remaining <= 0 || _zoom <= _minZoomFactor) {
      _refreshScrollStateAfterLayout();
      return;
    }
    final totalHeight = overflow + position.viewportDimension;
    final next = (_zoom * position.viewportDimension / totalHeight)
        .clamp(_minZoomFactor, _zoom)
        .toDouble();
    if (next >= _zoom) {
      _refreshScrollStateAfterLayout();
      return;
    }
    setState(() => _zoom = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _settleFitToHeight(remaining - 1);
    });
  }

  Widget _buildZoomAction() {
    final theme = Theme.of(context);
    final layoutMode = _layoutMode;
    return MenuAnchor(
      menuChildren: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            NexorSpacing.md,
            NexorSpacing.sm,
            NexorSpacing.md,
            NexorSpacing.xs,
          ),
          child: Text(
            'Zoom $_zoomPercent%',
            key: DocumentViewerPage.zoomPercentKey,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        MenuItemButton(
          key: DocumentViewerPage.zoomOutButtonKey,
          onPressed: _zoom <= _minZoomFactor ? null : _zoomOut,
          leadingIcon: const Icon(Icons.zoom_out),
          child: const Text('Zoom out'),
        ),
        MenuItemButton(
          key: DocumentViewerPage.zoomInButtonKey,
          onPressed: _zoom >= _maxZoomFactor ? null : _zoomIn,
          leadingIcon: const Icon(Icons.zoom_in),
          child: const Text('Zoom in'),
        ),
        const Divider(height: 1),
        MenuItemButton(
          key: DocumentViewerPage.fitWidthButtonKey,
          onPressed: _fitToWidth,
          leadingIcon: Icon(
            layoutMode == _ViewerLayoutMode.fitWidth
                ? Icons.check
                : Icons.fit_screen_outlined,
          ),
          child: const Text('Fit width'),
        ),
        MenuItemButton(
          key: DocumentViewerPage.fitHeightButtonKey,
          onPressed: _fitToHeight,
          leadingIcon: Icon(
            layoutMode == _ViewerLayoutMode.fitHeight
                ? Icons.check
                : Icons.fit_screen,
          ),
          child: const Text('Fit height'),
        ),
      ],
      builder: (context, controller, _) => IconButton(
        key: DocumentViewerPage.zoomButtonKey,
        tooltip: 'Zoom and layout, $_zoomPercent%',
        onPressed: () {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        },
        icon: const Icon(Icons.aspect_ratio),
      ),
    );
  }

  List<Widget> _buildActions() {
    if (_status != _ViewerStatus.ready) {
      return const <Widget>[];
    }
    if (_isRenaming) {
      return const <Widget>[
        _ViewerProgressIndicator(key: DocumentViewerPage.renamingIndicatorKey),
      ];
    }
    if (_isDeleting) {
      return const <Widget>[
        _ViewerProgressIndicator(key: DocumentViewerPage.deletingIndicatorKey),
      ];
    }
    final document = _document;
    final hasSearchableContent =
        document != null && _visibleParagraphs(document.sections).isNotEmpty;
    final hasContents =
        document != null && _visibleSections(document.sections).isNotEmpty;
    final hasNotes = _noteEntries().isNotEmpty;
    final canMutate = widget.controller.status == DocumentLibraryStatus.ready &&
        !widget.controller.isMutating;
    return <Widget>[
      if (hasSearchableContent)
        IconButton(
          key: DocumentViewerPage.searchButtonKey,
          tooltip: _isSearchOpen ? 'Close search' : 'Search document',
          onPressed: _toggleSearch,
          isSelected: _isSearchOpen,
          icon: const Icon(Icons.search),
          selectedIcon: const Icon(Icons.close),
        ),
      if (hasContents)
        IconButton(
          key: DocumentViewerPage.contentsButtonKey,
          tooltip: 'Table of contents',
          onPressed: () => unawaited(_openContents()),
          icon: const Icon(Icons.toc),
        ),
      if (hasContents) _buildZoomAction(),
      if (hasNotes)
        IconButton(
          key: DocumentViewerPage.notesButtonKey,
          tooltip: 'Notes overview',
          onPressed: _isSavingNote ? null : () => unawaited(_openNotes()),
          icon: const Icon(Icons.sticky_note_2_outlined),
        ),
      if (canMutate) ...[
        IconButton(
          key: DocumentViewerPage.editContentButtonKey,
          tooltip: 'Edit content',
          onPressed: () => unawaited(_editContent()),
          icon: const Icon(Icons.edit_note),
        ),
        IconButton(
          key: DocumentViewerPage.renameButtonKey,
          tooltip: 'Rename document',
          onPressed: () => unawaited(_rename()),
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          key: DocumentViewerPage.deleteButtonKey,
          tooltip: 'Delete document',
          onPressed: () => unawaited(_delete()),
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final currentSectionTitle = _currentSectionTitle;
    final document = _document;
    final pageTargets = _status == _ViewerStatus.ready && document != null
        ? _viewerPageTargets(document)
        : const <_ViewerPageTarget>[];
    final currentPageIndex = _currentPageIndex(pageTargets);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          currentSectionTitle ?? 'Document',
          key: DocumentViewerPage.currentSectionTitleKey,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          semanticsLabel: currentSectionTitle == null
              ? null
              : 'Current section: $currentSectionTitle',
        ),
        actions: _buildActions(),
        bottom: _status == _ViewerStatus.ready
            ? _ViewerReadingProgress(value: _readingProgress)
            : null,
      ),
      body: SafeArea(
        top: false,
        child: switch (_status) {
          _ViewerStatus.loading => const _ViewerLoadingView(),
          _ViewerStatus.error => _ViewerErrorView(
              error: _error,
              onRetry: _retry,
            ),
          _ViewerStatus.ready => Column(
              children: [
                if (_isSearchOpen)
                  _ViewerSearchPanel(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    statusText: _searchStatusText,
                    showClear: _searchController.text.isNotEmpty,
                    hasMatches: _searchOccurrences.isNotEmpty,
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) {
                      if (_searchOccurrences.isNotEmpty) {
                        _moveSearchMatch(1);
                      }
                    },
                    onClear: _clearSearch,
                    onPrevious: () => _moveSearchMatch(-1),
                    onNext: () => _moveSearchMatch(1),
                    showHighlightMatch:
                        widget.documentHighlightRepository != null,
                    currentMatchHighlighted: _currentMatchIsHighlighted,
                    highlightMatchEnabled:
                        widget.documentHighlightRepository != null &&
                            !_isSavingHighlight &&
                            _currentSearchOccurrence != null,
                    onHighlightMatch: () => unawaited(_toggleMatchHighlight()),
                  ),
                Expanded(
                  child: _ViewerContent(
                    document: _document!,
                    scrollController: _scrollController,
                    sectionKeys: _sectionKeys,
                    paragraphKeys: _paragraphKeys,
                    searchQuery: _searchQuery,
                    currentSearchOccurrence: _currentSearchOccurrence,
                    zoom: _zoom,
                    columnKey: _contentColumnKey,
                    notes: _notes,
                    noteActionsEnabled:
                        widget.documentNoteRepository != null && !_isSavingNote,
                    onAddNote: widget.documentNoteRepository == null
                        ? null
                        : (paragraph) => unawaited(_addNote(paragraph)),
                    onEditNote: widget.documentNoteRepository == null
                        ? null
                        : (note) => unawaited(_editNote(note)),
                    highlightedParagraphIds: <String>{
                      for (final highlight in _highlights)
                        highlight.paragraphId,
                    },
                    highlightActionsEnabled:
                        widget.documentHighlightRepository != null &&
                            !_isSavingHighlight,
                    onToggleHighlight: widget.documentHighlightRepository ==
                            null
                        ? null
                        : (paragraph) => unawaited(_toggleHighlight(paragraph)),
                    onToggleRangeHighlight:
                        widget.documentHighlightRepository == null
                            ? null
                            : (paragraph, start, end) => unawaited(
                                  _toggleRangeHighlight(
                                    paragraph,
                                    start: start,
                                    end: end,
                                  ),
                                ),
                    rangeHighlightsByParagraph: _rangeHighlightsByParagraph,
                  ),
                ),
                if (pageTargets.length > 1)
                  _ViewerPageNavigation(
                    targets: pageTargets,
                    currentIndex: currentPageIndex,
                    onSelect: (target) => unawaited(_jumpToPage(target)),
                  ),
              ],
            ),
        },
      ),
    );
  }
}

class _ViewerReadingProgress extends StatelessWidget
    implements PreferredSizeWidget {
  const _ViewerReadingProgress({required this.value});

  final double value;

  @override
  Size get preferredSize => const Size.fromHeight(NexorSpacing.xs);

  @override
  Widget build(BuildContext context) {
    return LinearProgressIndicator(
      key: DocumentViewerPage.readingProgressKey,
      value: value,
      minHeight: NexorSpacing.xs,
      semanticsLabel: 'Reading progress',
      semanticsValue: '${(value * 100).round()}%',
    );
  }
}

class _ViewerProgressIndicator extends StatelessWidget {
  const _ViewerProgressIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: NexorSpacing.lg),
      child: Center(
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _ViewerLoadingView extends StatelessWidget {
  const _ViewerLoadingView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: DocumentViewerPage.loadingViewKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: NexorSpacing.md),
          Text('Loading document…', style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _ViewerErrorView extends StatelessWidget {
  const _ViewerErrorView({required this.error, required this.onRetry});

  final DocumentException? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      key: DocumentViewerPage.errorViewKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(NexorSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 40,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: NexorSpacing.md),
                  Text(
                    "Couldn't open document",
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  Text(
                    _describeViewerError(error),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: NexorSpacing.xl),
                  FilledButton.icon(
                    key: DocumentViewerPage.retryButtonKey,
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewerContent extends StatelessWidget {
  const _ViewerContent({
    required this.document,
    required this.scrollController,
    required this.sectionKeys,
    required this.paragraphKeys,
    required this.searchQuery,
    required this.currentSearchOccurrence,
    required this.zoom,
    required this.columnKey,
    required this.notes,
    required this.noteActionsEnabled,
    required this.onAddNote,
    required this.onEditNote,
    required this.highlightedParagraphIds,
    required this.highlightActionsEnabled,
    required this.onToggleHighlight,
    required this.onToggleRangeHighlight,
    required this.rangeHighlightsByParagraph,
  });

  final Document document;
  final ScrollController scrollController;
  final Map<String, GlobalKey> sectionKeys;
  final Map<String, GlobalKey> paragraphKeys;
  final String searchQuery;
  final _SearchOccurrence? currentSearchOccurrence;
  final double zoom;
  final GlobalKey columnKey;
  final List<DocumentNote> notes;
  final bool noteActionsEnabled;
  final ValueChanged<ParagraphBlock>? onAddNote;
  final ValueChanged<DocumentNote>? onEditNote;
  final Set<String> highlightedParagraphIds;
  final bool highlightActionsEnabled;
  final ValueChanged<ParagraphBlock>? onToggleHighlight;
  final void Function(ParagraphBlock paragraph, int start, int end)?
      onToggleRangeHighlight;
  final Map<String, List<DocumentHighlight>> rangeHighlightsByParagraph;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notesByParagraph = <String, List<DocumentNote>>{};
    for (final note in notes) {
      (notesByParagraph[note.paragraphId] ??= <DocumentNote>[]).add(note);
    }
    final colorScheme = theme.colorScheme;
    final metadata = document.metadata;
    final provenance = document.provenance;
    final authors = metadata.authors.join(', ');
    final updated = MaterialLocalizations.of(context).formatShortDate(
      metadata.updatedAt.toLocal(),
    );
    final sections = _visibleSections(document.sections);
    final mediaQuery = MediaQuery.of(context);
    final textScaler = TextScaler.linear(
      mediaQuery.textScaler.scale(16) / 16 * zoom,
    );

    return MediaQuery(
      data: mediaQuery.copyWith(textScaler: textScaler),
      child: SingleChildScrollView(
        key: DocumentViewerPage.contentKey,
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(
          NexorSpacing.xl,
          NexorSpacing.xl,
          NexorSpacing.xl,
          NexorSpacing.huge,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              key: columnKey,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    metadata.title,
                    key: DocumentViewerPage.titleKey,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: NexorSpacing.sm),
                Row(
                  children: [
                    Icon(
                      documentSourceIcon(provenance.source),
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: NexorSpacing.xs),
                    Expanded(
                      child: Text(
                        '${documentSourceLabel(provenance.source)} · '
                        'Updated $updated',
                        key: DocumentViewerPage.metadataKey,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (authors.isNotEmpty) ...[
                  const SizedBox(height: NexorSpacing.xs),
                  Text(
                    authors,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: NexorSpacing.xxl),
                if (sections.isEmpty)
                  const _EmptyContentCard()
                else
                  for (var index = 0; index < sections.length; index++) ...[
                    if (index > 0) const SizedBox(height: NexorSpacing.xl),
                    _SectionView(
                      key: sectionKeys[sections[index].id],
                      section: sections[index],
                      paragraphKeys: paragraphKeys,
                      searchQuery: searchQuery,
                      currentSearchOccurrence: currentSearchOccurrence,
                      notes: notesByParagraph,
                      noteActionsEnabled: noteActionsEnabled,
                      onAddNote: onAddNote,
                      onEditNote: onEditNote,
                      highlightedParagraphIds: highlightedParagraphIds,
                      highlightActionsEnabled: highlightActionsEnabled,
                      onToggleHighlight: onToggleHighlight,
                      onToggleRangeHighlight: onToggleRangeHighlight,
                      rangeHighlightsByParagraph: rangeHighlightsByParagraph,
                    ),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({
    super.key,
    required this.section,
    required this.paragraphKeys,
    required this.searchQuery,
    required this.currentSearchOccurrence,
    required this.notes,
    required this.noteActionsEnabled,
    required this.onAddNote,
    required this.onEditNote,
    required this.highlightedParagraphIds,
    required this.highlightActionsEnabled,
    required this.onToggleHighlight,
    required this.onToggleRangeHighlight,
    required this.rangeHighlightsByParagraph,
  });

  final DocumentSection section;
  final Map<String, GlobalKey> paragraphKeys;
  final String searchQuery;
  final _SearchOccurrence? currentSearchOccurrence;
  final Map<String, List<DocumentNote>> notes;
  final bool noteActionsEnabled;
  final ValueChanged<ParagraphBlock>? onAddNote;
  final ValueChanged<DocumentNote>? onEditNote;
  final Set<String> highlightedParagraphIds;
  final bool highlightActionsEnabled;
  final ValueChanged<ParagraphBlock>? onToggleHighlight;
  final void Function(ParagraphBlock paragraph, int start, int end)?
      onToggleRangeHighlight;
  final Map<String, List<DocumentHighlight>> rangeHighlightsByParagraph;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paragraphs = <ParagraphBlock>[
      for (final block in section.blocks)
        if (block is ParagraphBlock && block.runs.isNotEmpty) block,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (section.title != null) ...[
          Semantics(
            header: true,
            child: Text(
              section.title!,
              key: ValueKey<String>('document-viewer-section-${section.id}'),
              style: theme.textTheme.titleMedium,
            ),
          ),
          if (paragraphs.isNotEmpty) const SizedBox(height: NexorSpacing.sm),
        ],
        for (var index = 0; index < paragraphs.length; index++) ...[
          if (index > 0) const SizedBox(height: NexorSpacing.md),
          _ParagraphView(
            key: paragraphKeys[paragraphs[index].id],
            paragraph: paragraphs[index],
            searchQuery: searchQuery,
            currentMatchRangeIndex:
                currentSearchOccurrence?.paragraphId == paragraphs[index].id
                    ? currentSearchOccurrence?.rangeIndex
                    : null,
            notes: notes[paragraphs[index].id] ?? const <DocumentNote>[],
            noteActionsEnabled: noteActionsEnabled,
            onAddNote: onAddNote,
            onEditNote: onEditNote,
            highlighted: highlightedParagraphIds.contains(paragraphs[index].id),
            highlightActionsEnabled: highlightActionsEnabled,
            onToggleHighlight: onToggleHighlight,
            onToggleRangeHighlight: onToggleRangeHighlight,
            rangeHighlights: rangeHighlightsByParagraph[paragraphs[index].id] ??
                const <DocumentHighlight>[],
          ),
        ],
      ],
    );
  }
}

class _ParagraphView extends StatelessWidget {
  const _ParagraphView({
    super.key,
    required this.paragraph,
    required this.searchQuery,
    required this.currentMatchRangeIndex,
    required this.notes,
    required this.noteActionsEnabled,
    required this.onAddNote,
    required this.onEditNote,
    required this.highlighted,
    required this.highlightActionsEnabled,
    required this.onToggleHighlight,
    required this.onToggleRangeHighlight,
    required this.rangeHighlights,
  });

  final ParagraphBlock paragraph;
  final String searchQuery;
  final int? currentMatchRangeIndex;
  final List<DocumentNote> notes;
  final bool noteActionsEnabled;
  final ValueChanged<ParagraphBlock>? onAddNote;
  final ValueChanged<DocumentNote>? onEditNote;
  final bool highlighted;
  final bool highlightActionsEnabled;
  final ValueChanged<ParagraphBlock>? onToggleHighlight;
  final void Function(ParagraphBlock paragraph, int start, int end)?
      onToggleRangeHighlight;
  final List<DocumentHighlight> rangeHighlights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final text = _paragraphText(paragraph);
    final paragraphKey = ValueKey<String>(
      'document-viewer-paragraph-${paragraph.id}',
    );
    final matches = _findSearchMatchRanges(text, searchQuery);
    final savedRanges = <_SearchMatchRange>[
      for (final highlight in rangeHighlights)
        if (highlight.start != null &&
            highlight.end != null &&
            highlight.start! >= 0 &&
            highlight.end! > highlight.start! &&
            highlight.end! <= text.length)
          _SearchMatchRange(start: highlight.start!, end: highlight.end!),
    ];
    final baseStyle = theme.textTheme.bodyLarge?.copyWith(
      height: 1.5,
      color: highlighted ? colorScheme.onTertiaryContainer : null,
    );
    final textAlign = switch (paragraph.alignment) {
      ParagraphAlignment.start => TextAlign.start,
      ParagraphAlignment.center => TextAlign.center,
      ParagraphAlignment.end => TextAlign.end,
    };
    final Widget body;
    if (matches.isEmpty && savedRanges.isEmpty) {
      body = Text(
        text,
        key: paragraphKey,
        style: baseStyle,
        textAlign: textAlign,
      );
    } else if (savedRanges.isEmpty) {
      final spans = <InlineSpan>[];
      var cursor = 0;
      for (var index = 0; index < matches.length; index++) {
        final match = matches[index];
        final isCurrent = index == currentMatchRangeIndex;
        if (match.start > cursor) {
          spans.add(TextSpan(text: text.substring(cursor, match.start)));
        }
        spans.add(
          TextSpan(
            text: text.substring(match.start, match.end),
            style: TextStyle(
              backgroundColor: isCurrent
                  ? colorScheme.primaryContainer
                  : colorScheme.secondaryContainer,
              color: isCurrent
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSecondaryContainer,
              fontWeight: isCurrent ? FontWeight.w600 : null,
            ),
          ),
        );
        cursor = match.end;
      }
      if (cursor < text.length) {
        spans.add(TextSpan(text: text.substring(cursor)));
      }
      body = Text.rich(
        TextSpan(style: baseStyle, children: spans),
        key: paragraphKey,
        textAlign: textAlign,
      );
    } else {
      final boundaries = <int>{0, text.length};
      for (final match in matches) {
        boundaries
          ..add(match.start)
          ..add(match.end);
      }
      for (final range in savedRanges) {
        boundaries
          ..add(range.start)
          ..add(range.end);
      }
      final points = boundaries.toList()..sort();
      final spans = <InlineSpan>[];
      for (var index = 0; index < points.length - 1; index++) {
        final start = points[index];
        final end = points[index + 1];
        if (end <= start) {
          continue;
        }
        final segment = text.substring(start, end);
        var matchIndex = -1;
        for (var i = 0; i < matches.length; i++) {
          if (matches[i].start <= start && end <= matches[i].end) {
            matchIndex = i;
            break;
          }
        }
        if (matchIndex >= 0) {
          final isCurrent = matchIndex == currentMatchRangeIndex;
          spans.add(
            TextSpan(
              text: segment,
              style: TextStyle(
                backgroundColor: isCurrent
                    ? colorScheme.primaryContainer
                    : colorScheme.secondaryContainer,
                color: isCurrent
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSecondaryContainer,
                fontWeight: isCurrent ? FontWeight.w600 : null,
              ),
            ),
          );
          continue;
        }
        final inSavedRange = savedRanges.any(
          (range) => range.start <= start && end <= range.end,
        );
        if (inSavedRange) {
          spans.add(
            TextSpan(
              text: segment,
              style: TextStyle(
                backgroundColor: colorScheme.primaryContainer,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          );
        } else {
          spans.add(TextSpan(text: segment));
        }
      }
      body = Text.rich(
        TextSpan(style: baseStyle, children: spans),
        key: paragraphKey,
        textAlign: textAlign,
      );
    }

    final onAddNote = this.onAddNote;
    final onEditNote = this.onEditNote;
    final onToggleHighlight = this.onToggleHighlight;
    final onToggleRangeHighlight = this.onToggleRangeHighlight;
    final selectableBody = onToggleRangeHighlight == null
        ? body
        : _ParagraphSelectionArea(
            text: text,
            rangeHighlights: rangeHighlights,
            actionsEnabled: highlightActionsEnabled,
            onToggleRange: (start, end) => onToggleRangeHighlight(
              paragraph,
              start,
              end,
            ),
            child: body,
          );
    final paragraphBody = highlighted
        ? Container(
            key: DocumentViewerPage.highlightContainerKey(paragraph.id),
            padding: const EdgeInsets.symmetric(
              horizontal: NexorSpacing.sm,
              vertical: NexorSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(NexorRadii.small),
            ),
            child: selectableBody,
          )
        : selectableBody;
    if (notes.isEmpty && onAddNote == null && onToggleHighlight == null) {
      return paragraphBody;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        paragraphBody,
        for (final note in notes) ...<Widget>[
          const SizedBox(height: NexorSpacing.sm),
          _ParagraphNoteCard(
            note: note,
            enabled: noteActionsEnabled,
            onEdit: onEditNote == null ? null : () => onEditNote(note),
          ),
        ],
        if (onAddNote != null || onToggleHighlight != null)
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (onToggleHighlight != null)
                  IconButton(
                    key: DocumentViewerPage.highlightButtonKey(paragraph.id),
                    tooltip: highlighted
                        ? 'Remove highlight'
                        : 'Highlight paragraph',
                    onPressed: highlightActionsEnabled
                        ? () => onToggleHighlight(paragraph)
                        : null,
                    isSelected: highlighted,
                    visualDensity: VisualDensity.compact,
                    iconSize: 20,
                    icon: const Icon(Icons.highlight_outlined),
                    selectedIcon: const Icon(Icons.highlight),
                  ),
                if (onAddNote != null)
                  IconButton(
                    key: DocumentViewerPage.noteButtonKey(paragraph.id),
                    tooltip: 'Add note',
                    onPressed:
                        noteActionsEnabled ? () => onAddNote(paragraph) : null,
                    visualDensity: VisualDensity.compact,
                    iconSize: 20,
                    icon: const Icon(Icons.note_add_outlined),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ParagraphSelectionArea extends StatefulWidget {
  const _ParagraphSelectionArea({
    required this.text,
    required this.rangeHighlights,
    required this.actionsEnabled,
    required this.onToggleRange,
    required this.child,
  });

  final String text;
  final List<DocumentHighlight> rangeHighlights;
  final bool actionsEnabled;
  final void Function(int start, int end) onToggleRange;
  final Widget child;

  @override
  State<_ParagraphSelectionArea> createState() =>
      _ParagraphSelectionAreaState();
}

class _ParagraphSelectionAreaState extends State<_ParagraphSelectionArea> {
  final SelectionListenerNotifier _selectionNotifier =
      SelectionListenerNotifier();

  @override
  void dispose() {
    _selectionNotifier.dispose();
    super.dispose();
  }

  SelectedContentRange? _selectedHighlightRange() {
    if (!_selectionNotifier.registered) {
      return null;
    }
    final range = _selectionNotifier.selection.range;
    if (range == null) {
      return null;
    }
    return _normalizeHighlightSelection(widget.text, range);
  }

  Widget _buildContextMenu(
    BuildContext context,
    SelectableRegionState selectableRegionState,
  ) {
    final buttonItems = selectableRegionState.contextMenuButtonItems;
    final range = _selectedHighlightRange();
    if (widget.actionsEnabled && range != null) {
      final isHighlighted = widget.rangeHighlights.any(
        (highlight) =>
            highlight.isRange &&
            highlight.start == range.startOffset &&
            highlight.end == range.endOffset,
      );
      buttonItems.insert(
        0,
        ContextMenuButtonItem(
          label: isHighlighted
              ? 'Remove selection highlight'
              : 'Highlight selection',
          onPressed: () {
            selectableRegionState.hideToolbar();
            selectableRegionState.clearSelection();
            widget.onToggleRange(range.startOffset, range.endOffset);
          },
        ),
      );
    }
    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: selectableRegionState.contextMenuAnchors,
      buttonItems: buttonItems,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      contextMenuBuilder: _buildContextMenu,
      child: SelectionListener(
        selectionNotifier: _selectionNotifier,
        child: widget.child,
      ),
    );
  }
}

class _ParagraphNoteCard extends StatelessWidget {
  const _ParagraphNoteCard({
    required this.note,
    required this.enabled,
    required this.onEdit,
  });

  final DocumentNote note;
  final bool enabled;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final onEdit = this.onEdit;
    return Card(
      key: DocumentViewerPage.noteCardKey(note.id),
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          NexorSpacing.md,
          NexorSpacing.md,
          NexorSpacing.xs,
          NexorSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: NexorSpacing.xxs),
              child: Icon(
                Icons.sticky_note_2_outlined,
                size: 18,
                color: colorScheme.onTertiaryContainer,
              ),
            ),
            const SizedBox(width: NexorSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Note',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(height: NexorSpacing.xxs),
                  Text(
                    note.text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onTertiaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                key: DocumentViewerPage.noteEditButtonKey(note.id),
                tooltip: 'Edit note',
                onPressed: enabled ? onEdit : null,
                visualDensity: VisualDensity.compact,
                iconSize: 20,
                color: colorScheme.onTertiaryContainer,
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
      ),
    );
  }
}

class _ViewerSearchPanel extends StatelessWidget {
  const _ViewerSearchPanel({
    required this.controller,
    required this.focusNode,
    required this.statusText,
    required this.showClear,
    required this.hasMatches,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onPrevious,
    required this.onNext,
    required this.showHighlightMatch,
    required this.currentMatchHighlighted,
    required this.highlightMatchEnabled,
    required this.onHighlightMatch,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String statusText;
  final bool showClear;
  final bool hasMatches;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool showHighlightMatch;
  final bool currentMatchHighlighted;
  final bool highlightMatchEnabled;
  final VoidCallback onHighlightMatch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            NexorSpacing.xl,
            NexorSpacing.sm,
            NexorSpacing.xl,
            NexorSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SearchBar(
                key: DocumentViewerPage.searchFieldKey,
                controller: controller,
                focusNode: focusNode,
                hintText: 'Search document',
                leading: const Icon(Icons.search),
                trailing: <Widget>[
                  if (showClear)
                    IconButton(
                      key: DocumentViewerPage.searchClearButtonKey,
                      tooltip: 'Clear search',
                      onPressed: onClear,
                      icon: const Icon(Icons.clear),
                    ),
                ],
                textInputAction: TextInputAction.search,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                onTapOutside: (_) => focusNode.unfocus(),
              ),
              const SizedBox(height: NexorSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        statusText,
                        key: DocumentViewerPage.searchStatusKey,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: DocumentViewerPage.searchPreviousButtonKey,
                    tooltip: 'Previous match',
                    onPressed: hasMatches ? onPrevious : null,
                    icon: const Icon(Icons.keyboard_arrow_up),
                  ),
                  IconButton(
                    key: DocumentViewerPage.searchNextButtonKey,
                    tooltip: 'Next match',
                    onPressed: hasMatches ? onNext : null,
                    icon: const Icon(Icons.keyboard_arrow_down),
                  ),
                  if (showHighlightMatch)
                    IconButton(
                      key: DocumentViewerPage.highlightMatchButtonKey,
                      tooltip: currentMatchHighlighted
                          ? 'Remove match highlight'
                          : 'Highlight match',
                      onPressed:
                          highlightMatchEnabled ? onHighlightMatch : null,
                      isSelected: currentMatchHighlighted,
                      icon: const Icon(Icons.highlight_outlined),
                      selectedIcon: const Icon(Icons.highlight),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewerPageNavigation extends StatelessWidget {
  const _ViewerPageNavigation({
    required this.targets,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<_ViewerPageTarget> targets;
  final int currentIndex;
  final ValueChanged<_ViewerPageTarget> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final target = targets[currentIndex];
    final previousTarget = currentIndex > 0 ? targets[currentIndex - 1] : null;
    final nextTarget =
        currentIndex < targets.length - 1 ? targets[currentIndex + 1] : null;
    final pageLabel = target.page.label;
    final positionLabel = 'Page ${target.position} of ${targets.length}';

    return Material(
      key: DocumentViewerPage.pageNavigationBarKey,
      color: colorScheme.surfaceContainer,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: NexorSpacing.sm,
            vertical: NexorSpacing.xs,
          ),
          child: Row(
            children: [
              IconButton(
                key: DocumentViewerPage.previousPageButtonKey,
                tooltip: 'Previous page',
                onPressed: previousTarget == null
                    ? null
                    : () => onSelect(previousTarget),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        pageLabel ?? positionLabel,
                        key: DocumentViewerPage.pageIndicatorKey,
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      if (pageLabel != null)
                        Text(
                          positionLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                key: DocumentViewerPage.nextPageButtonKey,
                tooltip: 'Next page',
                onPressed:
                    nextTarget == null ? null : () => onSelect(nextTarget),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionContentsSheet extends StatelessWidget {
  const _SectionContentsSheet({
    required this.sections,
    required this.currentSectionId,
  });

  final List<DocumentSection> sections;
  final String? currentSectionId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final entries = _contentsEntries(sections);

    return SafeArea(
      child: Column(
        key: DocumentViewerPage.contentsSheetKey,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              NexorSpacing.xl,
              NexorSpacing.sm,
              NexorSpacing.xl,
              NexorSpacing.sm,
            ),
            child: Text('Contents', style: theme.textTheme.titleLarge),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: NexorSpacing.lg),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                final section = entry.section;
                final isCurrent = section.id == currentSectionId;
                return ListTile(
                  key: ValueKey<String>(
                    'document-viewer-contents-item-${section.id}',
                  ),
                  selected: isCurrent,
                  selectedColor: colorScheme.onSecondaryContainer,
                  selectedTileColor: colorScheme.secondaryContainer,
                  leading: const Icon(Icons.notes_outlined),
                  title: Text(
                    entry.label,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.of(context).pop(section.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionContentsEntry {
  const _SectionContentsEntry({required this.section, required this.label});

  final DocumentSection section;
  final String label;
}

List<_SectionContentsEntry> _contentsEntries(List<DocumentSection> sections) {
  final entries = <_SectionContentsEntry>[];
  var untitledCount = 0;
  for (final section in sections) {
    final title = section.title;
    if (title == null) {
      untitledCount += 1;
    }
    entries.add(
      _SectionContentsEntry(
        section: section,
        label: title ?? 'Untitled section $untitledCount',
      ),
    );
  }
  return entries;
}

class _NotesOverviewSheet extends StatelessWidget {
  const _NotesOverviewSheet({required this.entries});

  final List<_NoteOverviewEntry> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final countLabel =
        entries.length == 1 ? '1 note' : '${entries.length} notes';

    return SafeArea(
      child: Column(
        key: DocumentViewerPage.notesSheetKey,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              NexorSpacing.xl,
              NexorSpacing.sm,
              NexorSpacing.xl,
              NexorSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text('Notes', style: theme.textTheme.titleLarge),
                ),
                Text(
                  countLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: NexorSpacing.lg),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return ListTile(
                  key: DocumentViewerPage.notesSheetItemKey(entry.note.id),
                  leading: Icon(
                    Icons.sticky_note_2_outlined,
                    color: colorScheme.tertiary,
                  ),
                  title: Text(
                    entry.note.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    _paragraphText(entry.paragraph),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.of(context).pop(entry.paragraph.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteOverviewEntry {
  const _NoteOverviewEntry({required this.paragraph, required this.note});

  final ParagraphBlock paragraph;
  final DocumentNote note;
}

List<_NoteOverviewEntry> _noteOverviewEntries(
  Document document,
  List<DocumentNote> notes,
) {
  final entries = <_NoteOverviewEntry>[];
  for (final paragraph in _visibleParagraphs(document.sections)) {
    for (final note in notes) {
      if (note.paragraphId == paragraph.id) {
        entries.add(_NoteOverviewEntry(paragraph: paragraph, note: note));
      }
    }
  }
  return entries;
}

class _ViewerPageTarget {
  const _ViewerPageTarget({
    required this.page,
    required this.firstParagraphId,
    required this.position,
  });

  final DocumentPage page;
  final String firstParagraphId;
  final int position;
}

List<_ViewerPageTarget> _viewerPageTargets(Document document) {
  if (document.pages.isEmpty) {
    return const <_ViewerPageTarget>[];
  }
  final firstParagraphByPage = <String, String>{};
  for (final paragraph in _visibleParagraphs(document.sections)) {
    final pageId = paragraph.pageId;
    if (pageId != null) {
      firstParagraphByPage.putIfAbsent(pageId, () => paragraph.id);
    }
  }
  final targets = <_ViewerPageTarget>[];
  for (final page in document.pages) {
    final firstParagraphId = firstParagraphByPage[page.id];
    if (firstParagraphId == null) {
      continue;
    }
    targets.add(
      _ViewerPageTarget(
        page: page,
        firstParagraphId: firstParagraphId,
        position: targets.length + 1,
      ),
    );
  }
  return targets;
}

class _EmptyContentCard extends StatelessWidget {
  const _EmptyContentCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      key: DocumentViewerPage.emptyContentKey,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.notes_outlined,
              size: 32,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: NexorSpacing.md),
            Text('No content yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: NexorSpacing.xs),
            Text(
              'This document has no text content yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<DocumentSection> _visibleSections(List<DocumentSection> sections) {
  return <DocumentSection>[
    for (final section in sections)
      if (section.title != null ||
          section.blocks.any(
            (block) => block is ParagraphBlock && block.runs.isNotEmpty,
          ))
        section,
  ];
}

List<ParagraphBlock> _visibleParagraphs(List<DocumentSection> sections) {
  return <ParagraphBlock>[
    for (final section in _visibleSections(sections))
      for (final block in section.blocks)
        if (block is ParagraphBlock && block.runs.isNotEmpty) block,
  ];
}

String _paragraphText(ParagraphBlock paragraph) {
  return paragraph.runs.map((run) => run.text).join();
}

SelectedContentRange? _normalizeHighlightSelection(
  String text,
  SelectedContentRange range,
) {
  final rawStart = range.startOffset;
  final rawEnd = range.endOffset;
  final lower = rawStart < rawEnd ? rawStart : rawEnd;
  final upper = rawStart < rawEnd ? rawEnd : rawStart;
  final start = lower < 0 ? 0 : (lower > text.length ? text.length : lower);
  final end = upper < 0 ? 0 : (upper > text.length ? text.length : upper);
  if (end <= start) {
    return null;
  }
  final selected = text.substring(start, end);
  final first = selected.indexOf(RegExp(r'\S'));
  final last = selected.lastIndexOf(RegExp(r'\S'));
  if (first < 0 || last < first) {
    return null;
  }
  return SelectedContentRange(
    startOffset: start + first,
    endOffset: start + last + 1,
  );
}

List<_SearchMatchRange> _findSearchMatchRanges(String text, String query) {
  final needle = query.toLowerCase();
  if (needle.isEmpty || text.isEmpty || !text.toLowerCase().contains(needle)) {
    return const <_SearchMatchRange>[];
  }

  final lowered = StringBuffer();
  final origins = <int>[];
  for (var index = 0; index < text.length; index++) {
    final loweredUnit = text[index].toLowerCase();
    lowered.write(loweredUnit);
    for (var offset = 0; offset < loweredUnit.length; offset++) {
      origins.add(index);
    }
  }

  final haystack = lowered.toString();
  final ranges = <_SearchMatchRange>[];
  var start = 0;
  while (start < haystack.length) {
    final matchStart = haystack.indexOf(needle, start);
    if (matchStart < 0) {
      break;
    }
    final matchEnd = matchStart + needle.length;
    ranges.add(
      _SearchMatchRange(
        start: origins[matchStart],
        end: origins[matchEnd - 1] + 1,
      ),
    );
    start = matchEnd;
  }
  return ranges;
}

List<_SearchOccurrence> _findSearchOccurrences(
  Document document,
  String query,
) {
  final occurrences = <_SearchOccurrence>[];
  for (final paragraph in _visibleParagraphs(document.sections)) {
    final ranges = _findSearchMatchRanges(_paragraphText(paragraph), query);
    for (var index = 0; index < ranges.length; index++) {
      occurrences.add(
        _SearchOccurrence(
          paragraphId: paragraph.id,
          rangeIndex: index,
          start: ranges[index].start,
          end: ranges[index].end,
        ),
      );
    }
  }
  return occurrences;
}

class _SearchOccurrence {
  const _SearchOccurrence({
    required this.paragraphId,
    required this.rangeIndex,
    required this.start,
    required this.end,
  });

  final String paragraphId;
  final int rangeIndex;
  final int start;
  final int end;
}

class _SearchMatchRange {
  const _SearchMatchRange({required this.start, required this.end});

  final int start;
  final int end;
}

List<DocumentSection> _titledSections(List<DocumentSection> sections) {
  return <DocumentSection>[
    for (final section in _visibleSections(sections))
      if (section.title != null) section,
  ];
}

String _describeViewerError(DocumentException? error) {
  return switch (error) {
    DocumentNotFoundException() =>
      'This document is no longer available in local storage.',
    UnsupportedDocumentSchemaException() =>
      'This document was saved by a newer version of NEXOR. Update the app to '
          'open it.',
    DocumentStorageException() =>
      'The document could not be read from local storage. The file may be '
          'damaged or unavailable. Try again.',
    DocumentOperationException() =>
      'The document could not be loaded from local storage. Please try again.',
    _ => 'The document could not be loaded. Please try again.',
  };
}

String _describeRenameError(DocumentException? error) {
  return switch (error) {
    DocumentNotFoundException() =>
      'This document is no longer available in local storage.',
    DocumentStorageException() =>
      "Couldn't save the new title to local storage. Check storage and try "
          'again.',
    InvalidDocumentException() =>
      "Couldn't rename the document because the title is invalid.",
    DocumentOperationException() =>
      "Couldn't rename the document. Please try again.",
    _ => "Couldn't rename the document. Wait for the library to update and "
        'try again.',
  };
}

String _describeDeleteError(DocumentException? error) {
  return switch (error) {
    DocumentNotFoundException() =>
      'This document is no longer available in local storage.',
    DocumentStorageException() =>
      "Couldn't delete the document from local storage. Check storage and try "
          'again.',
    DocumentOperationException() =>
      "Couldn't delete the document. Please try again.",
    _ => "Couldn't delete the document. Wait for the library to update and "
        'try again.',
  };
}

String _describeNoteError(DocumentException? error) {
  return switch (error) {
    DocumentStorageException() =>
      "Couldn't save the note to local storage. Check storage and try again.",
    InvalidDocumentException() =>
      "Couldn't save the note because its text is invalid.",
    _ => "Couldn't save the note. Please try again.",
  };
}

String _describeHighlightError(DocumentException? error) {
  return switch (error) {
    DocumentStorageException() =>
      "Couldn't save the highlight to local storage. Check storage and try "
          'again.',
    InvalidDocumentException() =>
      "Couldn't save the highlight because its paragraph is invalid.",
    _ => "Couldn't save the highlight. Please try again.",
  };
}
