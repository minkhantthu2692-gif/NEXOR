import '../domain/document.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_repository.dart';

typedef DocumentLibraryListener = void Function();

/// Lifecycle of the document library list.
enum DocumentLibraryStatus { loading, ready, error }

/// Owns document library state over a [DocumentRepository] and notifies
/// listeners.
///
/// This is pure Dart (no Flutter, widget, or platform imports) so it can be
/// unit tested directly. UI layers subscribe with [addListener] and read
/// [documents], [status], [loadError], [operationError], and [isMutating].
///
/// The library list is loaded with [load] or [refresh]. Mutations ([create],
/// [save], [delete]) require a ready library, run one at a time, and update
/// the in-memory list only after the repository succeeds. Unexpected failures
/// are wrapped as [DocumentOperationException].
final class DocumentLibraryController {
  DocumentLibraryController(this._repository);

  final DocumentRepository _repository;
  final List<DocumentLibraryListener> _listeners = <DocumentLibraryListener>[];

  List<Document> _documents = const <Document>[];
  DocumentLibraryStatus _status = DocumentLibraryStatus.loading;
  DocumentException? _loadError;
  DocumentException? _operationError;
  bool _isMutating = false;
  bool _isDisposed = false;
  int _loadToken = 0;

  /// Current library documents sorted by document ID.
  List<Document> get documents => _documents;
  DocumentLibraryStatus get status => _status;
  DocumentException? get loadError => _loadError;
  DocumentException? get operationError => _operationError;
  bool get isMutating => _isMutating;

  void addListener(DocumentLibraryListener listener) {
    if (_isDisposed) {
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(DocumentLibraryListener listener) {
    _listeners.remove(listener);
  }

  void dispose() {
    _isDisposed = true;
    _loadToken++;
    _listeners.clear();
  }

  /// Loads the document list and replaces the current library on success.
  ///
  /// Typed repository failures are kept in [loadError] with [status] set to
  /// [DocumentLibraryStatus.error]; the last successfully loaded list is kept.
  Future<void> load() => _reload();

  /// Re-lists the document library using the same state rules as [load].
  Future<void> refresh() => _reload();

  /// Reads one fresh document by [id] without changing the library list.
  ///
  /// Returns `null` when the document cannot be read; the typed failure is
  /// available from [operationError]. Does not require a loaded library.
  Future<Document?> loadDocument(String id) async {
    if (_isDisposed) {
      return null;
    }
    final hadError = _operationError != null;
    _operationError = null;
    if (hadError) {
      _notify();
    }

    try {
      final document = await _repository.read(id);
      if (_isDisposed) {
        return null;
      }
      return document;
    } on DocumentException catch (error) {
      if (!_isDisposed) {
        _operationError = error;
        _notify();
      }
      return null;
    } on Object {
      if (!_isDisposed) {
        _operationError = DocumentOperationException(
          'Document "$id" could not be loaded from local storage.',
        );
        _notify();
      }
      return null;
    }
  }

  /// Creates [document] and adds it to the library on success.
  ///
  /// Returns `false` without calling the repository when the controller is
  /// disposed, busy with another mutation, or the library is not ready.
  Future<bool> create(Document document) {
    return _mutate(
      action: () => _repository.create(document),
      applySuccess: () => _upsert(document),
      unexpectedFailureMessage:
          'Document "${document.id}" could not be created in local storage.',
    );
  }

  /// Saves changes to an existing [document] through the repository.
  ///
  /// Like [create], returns `false` without a repository call when the
  /// controller is disposed, busy with another mutation, or not ready.
  Future<bool> save(Document document) {
    return _mutate(
      action: () => _repository.update(document),
      applySuccess: () => _upsert(document),
      unexpectedFailureMessage:
          'Document "${document.id}" could not be saved to local storage.',
    );
  }

  /// Deletes the document with [id] and removes it from the library on success.
  Future<bool> delete(String id) {
    return _mutate(
      action: () => _repository.delete(id),
      applySuccess: () => _remove(id),
      unexpectedFailureMessage:
          'Document "$id" could not be deleted from local storage.',
    );
  }

  Future<void> _reload() async {
    if (_isDisposed || _isMutating) {
      return;
    }
    final token = ++_loadToken;
    _status = DocumentLibraryStatus.loading;
    _loadError = null;
    _operationError = null;
    _notify();

    try {
      final loaded = await _repository.list();
      if (_isDisposed || token != _loadToken) {
        return;
      }
      _documents = _sortedUnmodifiable(loaded);
      _status = DocumentLibraryStatus.ready;
    } on DocumentException catch (error) {
      if (_isDisposed || token != _loadToken) {
        return;
      }
      _loadError = error;
      _status = DocumentLibraryStatus.error;
    } on Object {
      if (_isDisposed || token != _loadToken) {
        return;
      }
      _loadError = const DocumentOperationException(
        'Document library could not be loaded from local storage.',
      );
      _status = DocumentLibraryStatus.error;
    }
    _notify();
  }

  Future<bool> _mutate({
    required Future<void> Function() action,
    required void Function() applySuccess,
    required String unexpectedFailureMessage,
  }) async {
    if (_isDisposed || _isMutating || _status != DocumentLibraryStatus.ready) {
      return false;
    }
    _isMutating = true;
    _operationError = null;
    _notify();

    var succeeded = false;
    try {
      await action();
      if (!_isDisposed) {
        applySuccess();
        succeeded = true;
      }
    } on DocumentException catch (error) {
      if (!_isDisposed) {
        _operationError = error;
      }
    } on Object {
      if (!_isDisposed) {
        _operationError = DocumentOperationException(unexpectedFailureMessage);
      }
    } finally {
      if (!_isDisposed) {
        _isMutating = false;
        _notify();
      }
    }
    return succeeded;
  }

  void _upsert(Document document) {
    final updated = <Document>[
      for (final existing in _documents)
        if (existing.id != document.id) existing,
      document,
    ];
    _documents = _sortedUnmodifiable(updated);
  }

  void _remove(String id) {
    _documents = List<Document>.unmodifiable(
      _documents.where((document) => document.id != id),
    );
  }

  List<Document> _sortedUnmodifiable(Iterable<Document> documents) {
    final sorted = documents.toList()..sort((a, b) => a.id.compareTo(b.id));
    return List<Document>.unmodifiable(sorted);
  }

  void _notify() {
    if (_isDisposed) {
      return;
    }
    for (final listener in List<DocumentLibraryListener>.of(_listeners)) {
      listener();
    }
  }
}
