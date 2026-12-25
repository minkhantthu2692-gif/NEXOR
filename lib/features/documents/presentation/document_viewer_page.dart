import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../application/document_library_controller.dart';
import '../application/document_renamer.dart';
import '../domain/document.dart';
import '../domain/document_block.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_section.dart';
import 'delete_document_dialog.dart';
import 'document_source_display.dart';
import 'rename_document_dialog.dart';

enum _ViewerStatus { loading, ready, error }

class DocumentViewerPage extends StatefulWidget {
  const DocumentViewerPage({
    super.key,
    required this.controller,
    required this.documentId,
    this.documentRenamer,
  });

  final DocumentLibraryController controller;
  final String documentId;
  final DocumentRenamer? documentRenamer;

  static const Key loadingViewKey = Key('document-viewer-loading');
  static const Key errorViewKey = Key('document-viewer-error');
  static const Key retryButtonKey = Key('document-viewer-retry-button');
  static const Key contentKey = Key('document-viewer-content');
  static const Key titleKey = Key('document-viewer-title');
  static const Key metadataKey = Key('document-viewer-metadata');
  static const Key emptyContentKey = Key('document-viewer-empty-content');
  static const Key contentsButtonKey = Key('document-viewer-contents-button');
  static const Key contentsSheetKey = Key('document-viewer-contents-sheet');
  static const Key renameButtonKey = Key('document-viewer-rename-button');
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
  final Map<String, GlobalKey> _sectionKeys = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant DocumentViewerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.documentId != widget.documentId) {
      _renameToken++;
      _deleteToken++;
      _isRenaming = false;
      _isDeleting = false;
      _document = null;
      _sectionKeys.clear();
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
    super.dispose();
  }

  Future<void> _load() async {
    final token = ++_loadToken;
    final document = await widget.controller.loadDocument(widget.documentId);
    if (!mounted || token != _loadToken) {
      return;
    }
    setState(() {
      if (document == null) {
        _error = widget.controller.operationError;
        _status = _ViewerStatus.error;
      } else {
        _document = document;
        _sectionKeys
          ..clear()
          ..addEntries(<MapEntry<String, GlobalKey>>[
            for (final section in _visibleSections(document.sections))
              if (section.title != null)
                MapEntry<String, GlobalKey>(section.id, GlobalKey()),
          ]);
        _error = null;
        _status = _ViewerStatus.ready;
      }
    });
  }

  void _retry() {
    setState(() {
      _error = null;
      _status = _ViewerStatus.loading;
    });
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
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(content: Text('Deleted "${document.metadata.title}"')),
      );
    } else {
      _showMessage(_describeDeleteError(widget.controller.operationError));
    }
  }

  Future<void> _openContents() async {
    final document = _document;
    if (document == null || _status != _ViewerStatus.ready) {
      return;
    }
    final sections = _titledSections(document.sections);
    if (sections.isEmpty) {
      return;
    }

    final selectedId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => _SectionContentsSheet(sections: sections),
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
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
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
    final hasContents =
        document != null && _titledSections(document.sections).isNotEmpty;
    final canMutate = widget.controller.status == DocumentLibraryStatus.ready &&
        !widget.controller.isMutating;
    return <Widget>[
      if (hasContents)
        IconButton(
          key: DocumentViewerPage.contentsButtonKey,
          tooltip: 'Table of contents',
          onPressed: () => unawaited(_openContents()),
          icon: const Icon(Icons.toc),
        ),
      if (canMutate) ...[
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document'),
        actions: _buildActions(),
      ),
      body: SafeArea(
        top: false,
        child: switch (_status) {
          _ViewerStatus.loading => const _ViewerLoadingView(),
          _ViewerStatus.error => _ViewerErrorView(
              error: _error,
              onRetry: _retry,
            ),
          _ViewerStatus.ready => _ViewerContent(
              document: _document!,
              sectionKeys: _sectionKeys,
            ),
        },
      ),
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
    required this.sectionKeys,
  });

  final Document document;
  final Map<String, GlobalKey> sectionKeys;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final metadata = document.metadata;
    final provenance = document.provenance;
    final authors = metadata.authors.join(', ');
    final updated = MaterialLocalizations.of(context).formatShortDate(
      metadata.updatedAt.toLocal(),
    );
    final sections = _visibleSections(document.sections);

    return SingleChildScrollView(
      key: DocumentViewerPage.contentKey,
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
                  ),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({super.key, required this.section});

  final DocumentSection section;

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
          Text(
            paragraphs[index].runs.map((run) => run.text).join(),
            key: ValueKey<String>(
              'document-viewer-paragraph-${paragraphs[index].id}',
            ),
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
        ],
      ],
    );
  }
}

class _SectionContentsSheet extends StatelessWidget {
  const _SectionContentsSheet({required this.sections});

  final List<DocumentSection> sections;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              itemCount: sections.length,
              itemBuilder: (context, index) {
                final section = sections[index];
                return ListTile(
                  key: ValueKey<String>(
                    'document-viewer-contents-item-${section.id}',
                  ),
                  leading: const Icon(Icons.notes_outlined),
                  title: Text(
                    section.title!,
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
