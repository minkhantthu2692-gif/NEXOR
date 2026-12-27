import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../application/document_content_editor.dart';
import '../application/document_library_controller.dart';
import '../domain/document.dart';
import '../domain/document_block.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_section.dart';
import '../domain/paragraph_alignment.dart';

enum _EditorStatus { loading, ready, error }

/// Minimal Material 3 content editor for one local document.
///
/// Scope (EDITOR-001, EDITOR-005): edit the visible text of paragraphs, set
/// each paragraph's horizontal alignment (start, center, end), append empty
/// paragraphs to existing sections, and remove paragraphs. It does not split,
/// merge, or reorder paragraphs, sections, or pages; it does not add or remove
/// sections; and it does not edit metadata, pages, or provenance.
class DocumentEditorPage extends StatefulWidget {
  const DocumentEditorPage({
    super.key,
    required this.controller,
    required this.documentId,
    this.contentEditor,
  });

  final DocumentLibraryController controller;
  final String documentId;
  final DocumentContentEditor? contentEditor;

  static Key paragraphFieldKey(String paragraphId) =>
      ValueKey<String>('document-editor-paragraph-field-$paragraphId');
  static Key alignmentSelectorKey(String paragraphId) =>
      ValueKey<String>('document-editor-alignment-$paragraphId');
  static Key alignmentOptionKey(
    String paragraphId,
    ParagraphAlignment alignment,
  ) =>
      ValueKey<String>(
        'document-editor-alignment-$paragraphId-${alignment.name}',
      );
  static Key addParagraphButtonKey(String sectionId) =>
      ValueKey<String>('document-editor-add-paragraph-$sectionId');
  static Key deleteParagraphButtonKey(String paragraphId) =>
      ValueKey<String>('document-editor-delete-paragraph-$paragraphId');
  static const Key loadingViewKey = Key('document-editor-loading');
  static const Key errorViewKey = Key('document-editor-error');
  static const Key retryButtonKey = Key('document-editor-retry-button');
  static const Key contentKey = Key('document-editor-content');
  static const Key emptyContentKey = Key('document-editor-empty-content');
  static const Key saveButtonKey = Key('document-editor-save-button');
  static const Key savingIndicatorKey = Key('document-editor-saving');

  @override
  State<DocumentEditorPage> createState() => _DocumentEditorPageState();
}

class _DocumentEditorPageState extends State<DocumentEditorPage> {
  _EditorStatus _status = _EditorStatus.loading;
  Document? _document;
  DocumentException? _error;
  int _loadToken = 0;
  int _saveToken = 0;
  bool _isSaving = false;
  bool _isStructureDirty = false;
  final Map<String, TextEditingController> _textControllers =
      <String, TextEditingController>{};
  final Map<String, ParagraphAlignment> _alignments =
      <String, ParagraphAlignment>{};
  final Map<String, String> _baselineText = <String, String>{};
  final Map<String, ParagraphAlignment> _baselineAlignments =
      <String, ParagraphAlignment>{};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant DocumentEditorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.documentId != widget.documentId) {
      _saveToken++;
      _clearFields();
      _isSaving = false;
      _document = null;
      _error = null;
      _status = _EditorStatus.loading;
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _loadToken++;
    _saveToken++;
    _clearFields();
    super.dispose();
  }

  void _clearFields() {
    for (final controller in _textControllers.values) {
      controller.dispose();
    }
    _textControllers.clear();
    _alignments.clear();
    _baselineText.clear();
    _baselineAlignments.clear();
    _isStructureDirty = false;
  }

  void _seedFields(Document document) {
    for (final section in document.sections) {
      for (final block in section.blocks) {
        if (block is! ParagraphBlock) {
          continue;
        }
        final text = block.runs.map((run) => run.text).join();
        _textControllers[block.id] = TextEditingController(text: text);
        _alignments[block.id] = block.alignment;
        _baselineText[block.id] = text;
        _baselineAlignments[block.id] = block.alignment;
      }
    }
  }

  Future<void> _load() async {
    final token = ++_loadToken;
    final document = await widget.controller.loadDocument(widget.documentId);
    if (!mounted || token != _loadToken) {
      return;
    }
    _clearFields();
    if (document != null) {
      _seedFields(document);
    }
    setState(() {
      if (document == null) {
        _document = null;
        _error = widget.controller.operationError;
        _status = _EditorStatus.error;
      } else {
        _document = document;
        _error = null;
        _status = _EditorStatus.ready;
      }
    });
  }

  void _retry() {
    _saveToken++;
    _clearFields();
    setState(() {
      _isSaving = false;
      _document = null;
      _error = null;
      _status = _EditorStatus.loading;
    });
    unawaited(_load());
  }

  bool get _hasChanges {
    final document = _document;
    if (document == null || _status != _EditorStatus.ready) {
      return false;
    }
    if (_isStructureDirty) {
      return true;
    }
    for (final entry in _textControllers.entries) {
      if (entry.value.text != _baselineText[entry.key]) {
        return true;
      }
      if (_alignments[entry.key] != _baselineAlignments[entry.key]) {
        return true;
      }
    }
    return false;
  }

  bool get _canSave {
    return _status == _EditorStatus.ready &&
        !_isSaving &&
        _hasChanges &&
        widget.controller.status == DocumentLibraryStatus.ready &&
        !widget.controller.isMutating;
  }

  void _onFieldChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onAlignmentChanged(String paragraphId, ParagraphAlignment alignment) {
    setState(() {
      _alignments[paragraphId] = alignment;
    });
  }

  void _addParagraph(String sectionId) {
    final document = _document;
    if (document == null || _isSaving || _status != _EditorStatus.ready) {
      return;
    }
    final editor = widget.contentEditor ?? DocumentContentEditor();
    try {
      final updated = editor.addParagraph(document, sectionId: sectionId);
      final section = updated.sections.firstWhere(
        (section) => section.id == sectionId,
      );
      final paragraph = section.blocks.last as ParagraphBlock;
      final controller = TextEditingController();
      setState(() {
        _document = updated;
        _isStructureDirty = true;
        _textControllers[paragraph.id] = controller;
        _alignments[paragraph.id] = paragraph.alignment;
        _baselineText[paragraph.id] = '';
        _baselineAlignments[paragraph.id] = paragraph.alignment;
      });
    } on DocumentException {
      _showMessage(
        "Couldn't add a paragraph because the document content is invalid.",
      );
    }
  }

  void _deleteParagraph(String paragraphId) {
    final document = _document;
    if (document == null || _isSaving || _status != _EditorStatus.ready) {
      return;
    }
    final editor = widget.contentEditor ?? DocumentContentEditor();
    try {
      final updated = editor.removeParagraph(
        document,
        paragraphId: paragraphId,
      );
      final controller = _textControllers.remove(paragraphId);
      setState(() {
        _document = updated;
        _isStructureDirty = true;
        _alignments.remove(paragraphId);
        _baselineText.remove(paragraphId);
        _baselineAlignments.remove(paragraphId);
      });
      controller?.dispose();
    } on DocumentException {
      _showMessage(
        "Couldn't delete the paragraph because the document content is "
        'invalid.',
      );
    }
  }

  Future<void> _save() async {
    final document = _document;
    if (document == null || !_canSave) {
      return;
    }
    final editor = widget.contentEditor ?? DocumentContentEditor();
    var updated = document;
    try {
      for (final section in document.sections) {
        for (final block in section.blocks) {
          if (block is! ParagraphBlock) {
            continue;
          }
          final textController = _textControllers[block.id];
          if (textController == null) {
            continue;
          }
          if (textController.text != _baselineText[block.id]) {
            updated = editor.updateParagraphText(
              updated,
              paragraphId: block.id,
              text: textController.text,
            );
          }
          final alignment = _alignments[block.id] ?? block.alignment;
          if (alignment != block.alignment) {
            updated = editor.updateParagraphAlignment(
              updated,
              paragraphId: block.id,
              alignment: alignment,
            );
          }
        }
      }
    } on DocumentException catch (error) {
      _showMessage(_describeEditorSaveError(error));
      return;
    }

    final token = ++_saveToken;
    setState(() => _isSaving = true);
    final saved = await widget.controller.save(updated);
    if (!mounted || token != _saveToken) {
      return;
    }
    setState(() {
      _isSaving = false;
      if (saved) {
        _document = updated;
        _isStructureDirty = false;
        for (final entry in _textControllers.entries) {
          _baselineText[entry.key] = entry.value.text;
        }
        _baselineAlignments
          ..clear()
          ..addAll(_alignments);
      }
    });
    if (saved) {
      _showMessage('Changes saved');
    } else {
      _showMessage(_describeEditorSaveError(widget.controller.operationError));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final document = _document!;
    final sections = <DocumentSection>[
      for (final section in document.sections)
        if (section.title != null ||
            section.blocks.any((block) => block is ParagraphBlock))
          section,
    ];
    if (sections.isEmpty) {
      final sectionId = document.sections.first.id;
      return _EditorEmptyView(
        addButtonKey: DocumentEditorPage.addParagraphButtonKey(sectionId),
        enabled: !_isSaving,
        onAddParagraph: () => _addParagraph(sectionId),
      );
    }

    return SingleChildScrollView(
      key: DocumentEditorPage.contentKey,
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  document.metadata.title,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: NexorSpacing.xs),
              Text(
                'Add, edit, or remove paragraphs, then save.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: NexorSpacing.xxl),
              for (var index = 0; index < sections.length; index++) ...[
                if (index > 0) const SizedBox(height: NexorSpacing.xl),
                _EditorSectionView(
                  section: sections[index],
                  textControllers: _textControllers,
                  alignments: _alignments,
                  enabled: !_isSaving,
                  onFieldChanged: _onFieldChanged,
                  onAlignmentChanged: _onAlignmentChanged,
                  onAddParagraph: () => _addParagraph(sections[index].id),
                  onDeleteParagraph: _deleteParagraph,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit document'),
        actions: _status == _EditorStatus.ready
            ? <Widget>[
                if (_isSaving)
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: NexorSpacing.md,
                    ),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          key: DocumentEditorPage.savingIndicatorKey,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  ),
                IconButton(
                  key: DocumentEditorPage.saveButtonKey,
                  tooltip: _isSaving
                      ? 'Saving…'
                      : _hasChanges
                          ? 'Save changes'
                          : 'No changes to save',
                  onPressed: _canSave ? () => unawaited(_save()) : null,
                  icon: const Icon(Icons.save_outlined),
                ),
              ]
            : const <Widget>[],
      ),
      body: SafeArea(
        top: false,
        child: switch (_status) {
          _EditorStatus.loading => const _EditorLoadingView(),
          _EditorStatus.error => _EditorErrorView(
              error: _error,
              onRetry: _retry,
            ),
          _EditorStatus.ready => _buildContent(context),
        },
      ),
    );
  }
}

class _EditorSectionView extends StatelessWidget {
  const _EditorSectionView({
    required this.section,
    required this.textControllers,
    required this.alignments,
    required this.enabled,
    required this.onFieldChanged,
    required this.onAlignmentChanged,
    required this.onAddParagraph,
    required this.onDeleteParagraph,
  });

  final DocumentSection section;
  final Map<String, TextEditingController> textControllers;
  final Map<String, ParagraphAlignment> alignments;
  final bool enabled;
  final VoidCallback onFieldChanged;
  final void Function(String paragraphId, ParagraphAlignment alignment)
      onAlignmentChanged;
  final VoidCallback onAddParagraph;
  final ValueChanged<String> onDeleteParagraph;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paragraphs = <ParagraphBlock>[
      for (final block in section.blocks)
        if (block is ParagraphBlock) block,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (section.title != null) ...<Widget>[
          Semantics(
            header: true,
            child: Text(
              section.title!,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: NexorSpacing.md),
        ],
        for (var index = 0; index < paragraphs.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: NexorSpacing.lg),
          _ParagraphEditorField(
            paragraph: paragraphs[index],
            controller: textControllers[paragraphs[index].id],
            alignment:
                alignments[paragraphs[index].id] ?? paragraphs[index].alignment,
            enabled: enabled,
            onFieldChanged: onFieldChanged,
            onAlignmentChanged: (alignment) => onAlignmentChanged(
              paragraphs[index].id,
              alignment,
            ),
            onDelete: () => onDeleteParagraph(paragraphs[index].id),
          ),
        ],
        if (paragraphs.isNotEmpty) const SizedBox(height: NexorSpacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: DocumentEditorPage.addParagraphButtonKey(section.id),
            onPressed: enabled ? onAddParagraph : null,
            icon: const Icon(Icons.add),
            label: const Text('Add paragraph'),
          ),
        ),
      ],
    );
  }
}

class _ParagraphEditorField extends StatelessWidget {
  const _ParagraphEditorField({
    required this.paragraph,
    required this.controller,
    required this.alignment,
    required this.enabled,
    required this.onFieldChanged,
    required this.onAlignmentChanged,
    required this.onDelete,
  });

  final ParagraphBlock paragraph;
  final TextEditingController? controller;
  final ParagraphAlignment alignment;
  final bool enabled;
  final VoidCallback onFieldChanged;
  final ValueChanged<ParagraphAlignment> onAlignmentChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textController = controller;
    final textAlign = switch (alignment) {
      ParagraphAlignment.start => TextAlign.start,
      ParagraphAlignment.center => TextAlign.center,
      ParagraphAlignment.end => TextAlign.end,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (textController != null)
          TextField(
            key: DocumentEditorPage.paragraphFieldKey(paragraph.id),
            controller: textController,
            enabled: enabled,
            minLines: 1,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            textAlign: textAlign,
            decoration: const InputDecoration(hintText: 'Paragraph text'),
            onChanged: (_) => onFieldChanged(),
          ),
        const SizedBox(height: NexorSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<ParagraphAlignment>(
                  key: DocumentEditorPage.alignmentSelectorKey(paragraph.id),
                  showSelectedIcon: false,
                  segments: <ButtonSegment<ParagraphAlignment>>[
                    for (final option in ParagraphAlignment.values)
                      ButtonSegment<ParagraphAlignment>(
                        value: option,
                        icon: Tooltip(
                          message: 'Align ${option.name}',
                          child: Icon(
                            _alignmentIcon(option),
                            key: DocumentEditorPage.alignmentOptionKey(
                              paragraph.id,
                              option,
                            ),
                          ),
                        ),
                      ),
                  ],
                  selected: <ParagraphAlignment>{alignment},
                  onSelectionChanged: enabled
                      ? (selection) {
                          if (selection.isNotEmpty) {
                            onAlignmentChanged(selection.first);
                          }
                        }
                      : null,
                ),
              ),
            ),
            IconButton(
              key: DocumentEditorPage.deleteParagraphButtonKey(paragraph.id),
              tooltip: 'Delete paragraph',
              onPressed: enabled ? onDelete : null,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ],
    );
  }
}

class _EditorLoadingView extends StatelessWidget {
  const _EditorLoadingView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: DocumentEditorPage.loadingViewKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(),
          const SizedBox(height: NexorSpacing.md),
          Text('Loading document…', style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _EditorErrorView extends StatelessWidget {
  const _EditorErrorView({required this.error, required this.onRetry});

  final DocumentException? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      key: DocumentEditorPage.errorViewKey,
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
                children: <Widget>[
                  Icon(
                    Icons.error_outline,
                    size: 40,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: NexorSpacing.md),
                  Text(
                    "Couldn't open the editor",
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  Text(
                    _describeEditorLoadError(error),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: NexorSpacing.xl),
                  FilledButton.icon(
                    key: DocumentEditorPage.retryButtonKey,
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

class _EditorEmptyView extends StatelessWidget {
  const _EditorEmptyView({
    required this.addButtonKey,
    required this.enabled,
    required this.onAddParagraph,
  });

  final Key addButtonKey;
  final bool enabled;
  final VoidCallback onAddParagraph;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      key: DocumentEditorPage.emptyContentKey,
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
                children: <Widget>[
                  Icon(
                    Icons.edit_note,
                    size: 40,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: NexorSpacing.md),
                  Text(
                    'No paragraphs to edit',
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  Text(
                    'This document has no paragraphs yet. Add a paragraph to '
                    'start writing.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: NexorSpacing.xl),
                  FilledButton.icon(
                    key: addButtonKey,
                    onPressed: enabled ? onAddParagraph : null,
                    icon: const Icon(Icons.add),
                    label: const Text('Add paragraph'),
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

IconData _alignmentIcon(ParagraphAlignment alignment) {
  return switch (alignment) {
    ParagraphAlignment.start => Icons.format_align_left,
    ParagraphAlignment.center => Icons.format_align_center,
    ParagraphAlignment.end => Icons.format_align_right,
  };
}

String _describeEditorLoadError(DocumentException? error) {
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

String _describeEditorSaveError(DocumentException? error) {
  return switch (error) {
    DocumentNotFoundException() =>
      'This document is no longer available in local storage.',
    UnsupportedDocumentSchemaException() =>
      'This document was saved by a newer version of NEXOR. Update the app to '
          'open it.',
    DocumentStorageException() =>
      "Couldn't save the changes to local storage. Check storage and try "
          'again.',
    InvalidDocumentException() =>
      "Couldn't save the changes because the document content is invalid.",
    DocumentOperationException() => "Couldn't save the changes. Please try "
        'again.',
    _ => "Couldn't save the changes. Wait for the library to update and try "
        'again.',
  };
}
