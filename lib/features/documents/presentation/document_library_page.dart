import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../application/document_content_editor.dart';
import '../application/document_library_controller.dart';
import '../application/document_renamer.dart';
import '../application/document_note_editor.dart';
import '../application/new_document_factory.dart';
import '../domain/document.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_highlight_repository.dart';
import '../domain/document_note_repository.dart';
import 'document_source_display.dart';
import 'document_viewer_page.dart';
import 'new_document_dialog.dart';

/// Material 3 document library rendered on the Home destination.
///
/// Shows the loading, error, empty, and list states of a
/// [DocumentLibraryController], supports creating a new local document from a
/// title prompt, and opens a document viewer that can rename or delete the
/// selected document. It does not edit content or import documents.
class DocumentLibraryPage extends StatefulWidget {
  const DocumentLibraryPage({
    super.key,
    required this.controller,
    this.newDocumentFactory,
    this.documentRenamer,
    this.documentNoteRepository,
    this.documentNoteEditor,
    this.documentHighlightRepository,
    this.documentContentEditor,
    this.onOpenDocument,
    this.onOpenTranslator,
  });

  final DocumentLibraryController controller;
  final NewDocumentFactory? newDocumentFactory;
  final DocumentRenamer? documentRenamer;
  final DocumentNoteRepository? documentNoteRepository;
  final DocumentNoteEditor? documentNoteEditor;
  final DocumentHighlightRepository? documentHighlightRepository;
  final DocumentContentEditor? documentContentEditor;
  final ValueChanged<Document>? onOpenDocument;

  /// Opens the Translator when provided; the button is hidden otherwise.
  final VoidCallback? onOpenTranslator;

  static const Key loadingViewKey = Key('document-library-loading');
  static const Key emptyViewKey = Key('document-library-empty');
  static const Key errorViewKey = Key('document-library-error');
  static const Key staleBannerKey = Key('document-library-stale-banner');
  static const Key retryButtonKey = Key('document-library-retry-button');
  static const Key listKey = Key('document-library-list');
  static const Key createButtonKey = Key('document-library-create-button');
  static const Key translatorButtonKey =
      Key('document-library-translator-button');

  @override
  State<DocumentLibraryPage> createState() => _DocumentLibraryPageState();
}

class _DocumentLibraryPageState extends State<DocumentLibraryPage> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onLibraryChanged);
  }

  @override
  void didUpdateWidget(covariant DocumentLibraryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onLibraryChanged);
      widget.controller.addListener(_onLibraryChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onLibraryChanged);
    super.dispose();
  }

  void _onLibraryChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _retry() {
    unawaited(widget.controller.load());
  }

  Future<void> _openDocument(Document document) async {
    final onOpenDocument = widget.onOpenDocument;
    if (onOpenDocument != null) {
      onOpenDocument(document);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DocumentViewerPage(
          controller: widget.controller,
          documentId: document.id,
          documentRenamer: widget.documentRenamer,
          documentNoteRepository: widget.documentNoteRepository,
          documentNoteEditor: widget.documentNoteEditor,
          documentHighlightRepository: widget.documentHighlightRepository,
          documentContentEditor: widget.documentContentEditor,
        ),
      ),
    );
  }

  Future<void> _createDocument() async {
    final title = await showNewDocumentDialog(context);
    if (!mounted || title == null) {
      return;
    }

    final Document document;
    try {
      document = (widget.newDocumentFactory ?? NewDocumentFactory()).create(
        title: title,
      );
    } on DocumentException catch (error) {
      _showMessage(_describeCreateError(error));
      return;
    }

    final created = await widget.controller.create(document);
    if (!mounted) {
      return;
    }
    if (created) {
      _showMessage('Created "${document.metadata.title}"');
    } else {
      _showMessage(_describeCreateError(widget.controller.operationError));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final canCreate = controller.status == DocumentLibraryStatus.ready;
    return SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                if (widget.onOpenTranslator != null)
                  _QuickActions(onOpenTranslator: widget.onOpenTranslator!),
                Expanded(
                  child: switch (controller.status) {
                    DocumentLibraryStatus.loading =>
                      const _LibraryLoadingView(),
                    DocumentLibraryStatus.error => controller.documents.isEmpty
                        ? _LibraryErrorView(
                            error: controller.loadError,
                            onRetry: _retry,
                          )
                        : _LibraryList(
                            documents: controller.documents,
                            onRetry: _retry,
                            onOpen: _openDocument,
                          ),
                    DocumentLibraryStatus.ready => controller.documents.isEmpty
                        ? const _LibraryEmptyView()
                        : _LibraryList(
                            documents: controller.documents,
                            onOpen: _openDocument,
                          ),
                  },
                ),
              ],
            ),
          ),
          if (canCreate)
            Positioned(
              right: NexorSpacing.lg,
              bottom: NexorSpacing.lg,
              child: FloatingActionButton.extended(
                key: DocumentLibraryPage.createButtonKey,
                tooltip: controller.isMutating
                    ? 'Creating document…'
                    : 'Create a new document',
                onPressed: controller.isMutating
                    ? null
                    : () => unawaited(_createDocument()),
                icon: const Icon(Icons.add),
                label: Text(
                  controller.isMutating ? 'Creating…' : 'New document',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onOpenTranslator});

  final VoidCallback onOpenTranslator;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.lg,
        0,
      ),
      child: Row(
        children: [
          FilledButton.tonalIcon(
            key: DocumentLibraryPage.translatorButtonKey,
            onPressed: onOpenTranslator,
            icon: const Icon(Icons.translate),
            label: const Text('Translator'),
          ),
        ],
      ),
    );
  }
}

class _LibraryLoadingView extends StatelessWidget {
  const _LibraryLoadingView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: DocumentLibraryPage.loadingViewKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: NexorSpacing.md),
          Text('Loading documents…', style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _LibraryEmptyView extends StatelessWidget {
  const _LibraryEmptyView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      key: DocumentLibraryPage.emptyViewKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          NexorSpacing.xl,
          NexorSpacing.xl,
          NexorSpacing.xl,
          NexorSpacing.huge * 2,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.library_books_outlined,
                    size: 40,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: NexorSpacing.md),
                  Text(
                    'No documents yet',
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  Text(
                    'Documents saved on this device will appear here.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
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

class _LibraryErrorView extends StatelessWidget {
  const _LibraryErrorView({required this.error, required this.onRetry});

  final DocumentException? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      key: DocumentLibraryPage.errorViewKey,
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
                    "Couldn't load documents",
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  Text(
                    _describeLoadError(error),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: NexorSpacing.xl),
                  FilledButton.icon(
                    key: DocumentLibraryPage.retryButtonKey,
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

class _StaleLibraryBanner extends StatelessWidget {
  const _StaleLibraryBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      key: DocumentLibraryPage.staleBannerKey,
      margin: EdgeInsets.zero,
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: colorScheme.onErrorContainer),
            const SizedBox(width: NexorSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Couldn't refresh documents",
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: NexorSpacing.xxs),
                  Text(
                    'Showing the last loaded library. Check local storage and '
                    'try again.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  TextButton.icon(
                    key: DocumentLibraryPage.retryButtonKey,
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: colorScheme.onErrorContainer,
                    ),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryList extends StatelessWidget {
  const _LibraryList({
    required this.documents,
    required this.onOpen,
    this.onRetry,
  });

  final List<Document> documents;
  final ValueChanged<Document> onOpen;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final countLabel =
        documents.length == 1 ? '1 document' : '${documents.length} documents';
    final retry = onRetry;

    return ListView(
      key: DocumentLibraryPage.listKey,
      padding: const EdgeInsets.fromLTRB(
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.huge * 2,
      ),
      children: [
        if (retry != null) ...[
          _StaleLibraryBanner(onRetry: retry),
          const SizedBox(height: NexorSpacing.lg),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: NexorSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Document library',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: NexorSpacing.sm),
              Text(
                countLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: NexorSpacing.sm),
        for (var index = 0; index < documents.length; index++) ...[
          if (index > 0) const SizedBox(height: NexorSpacing.sm),
          _DocumentCard(
            document: documents[index],
            onTap: () => onOpen(documents[index]),
          ),
        ],
      ],
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({required this.document, required this.onTap});

  final Document document;
  final VoidCallback onTap;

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

    return Card(
      key: ValueKey<String>('document-card-${document.id}'),
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: NexorSpacing.lg,
          vertical: NexorSpacing.sm,
        ),
        leading: CircleAvatar(
          backgroundColor: colorScheme.secondaryContainer,
          foregroundColor: colorScheme.onSecondaryContainer,
          child: Icon(documentSourceIcon(provenance.source), size: 20),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: colorScheme.onSurfaceVariant,
        ),
        title: Text(
          metadata.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: NexorSpacing.xxs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (authors.isNotEmpty)
                Text(
                  authors,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              Text(
                '${documentSourceLabel(provenance.source)} · '
                'Updated $updated',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        isThreeLine: authors.isNotEmpty,
      ),
    );
  }
}

String _describeCreateError(DocumentException? error) {
  return switch (error) {
    DocumentStorageException() =>
      "Couldn't save the document to local storage. Check storage and try "
          'again.',
    DocumentAlreadyExistsException() =>
      "Couldn't create the document because its identifier is already in use. "
          'Try again.',
    InvalidDocumentException() =>
      "Couldn't create the document because the title is invalid.",
    _ => "Couldn't create the document. Wait for the library to update and "
        'try again.',
  };
}

String _describeLoadError(DocumentException? error) {
  return switch (error) {
    UnsupportedDocumentSchemaException() =>
      'A document was saved by a newer version of NEXOR. Update the app to '
          'open this library.',
    DocumentStorageException() =>
      'Documents could not be read from local storage. The library files may '
          'be damaged or unavailable. Try again.',
    DocumentOperationException() =>
      'Documents could not be loaded from local storage. Please try again.',
    _ => 'Documents could not be loaded. Please try again.',
  };
}
