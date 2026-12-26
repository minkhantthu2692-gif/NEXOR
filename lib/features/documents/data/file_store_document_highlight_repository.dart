import 'dart:convert';
import 'dart:typed_data';

import '../../../core/errors/storage_exceptions.dart';
import '../../../core/storage/file_store.dart';
import '../../../core/storage/storage_path.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_highlight.dart';
import '../domain/document_highlight_repository.dart';
import 'document_highlight_json_codec.dart';

/// Stores each document's highlights as one JSON file in app-managed local
/// storage.
///
/// Files live under `document_highlights/` and use the same hex-encoded ID
/// file name scheme as [FileStoreDocumentRepository]
/// (`highlights-<hex id>.json`). A missing file means the document has no
/// highlights.
final class FileStoreDocumentHighlightRepository
    implements DocumentHighlightRepository {
  FileStoreDocumentHighlightRepository(
    this._store, {
    DocumentHighlightJsonCodec codec = const DocumentHighlightJsonCodec(),
  }) : _codec = codec;

  static const int _maxIdUtf8Bytes = 120;
  static final StoragePath _directoryPath = StoragePath.parse(
    'document_highlights',
  );

  final FileStore _store;
  final DocumentHighlightJsonCodec _codec;

  @override
  Future<List<DocumentHighlight>> read(String documentId) async {
    final path = _pathForId(documentId);
    final Uint8List bytes;
    try {
      if (!await _store.exists(path)) {
        return const <DocumentHighlight>[];
      }
      bytes = await _store.readBytes(path);
    } on StorageException catch (error) {
      throw DocumentStorageException(
        'read highlights',
        documentId: documentId,
        cause: error,
      );
    }

    final String raw;
    try {
      raw = utf8.decode(bytes);
    } on FormatException catch (error) {
      throw DocumentStorageException(
        'read highlights',
        documentId: documentId,
        cause: error,
      );
    }

    try {
      return _codec.decode(raw, documentId: documentId);
    } on UnsupportedDocumentSchemaException {
      rethrow;
    } on DocumentException catch (error) {
      throw DocumentStorageException(
        'read highlights',
        documentId: documentId,
        cause: error,
      );
    }
  }

  @override
  Future<void> write(
    String documentId,
    List<DocumentHighlight> highlights,
  ) async {
    final path = _pathForId(documentId);
    final Uint8List bytes;
    try {
      bytes = Uint8List.fromList(
        utf8.encode(
          _codec.encode(documentId: documentId, highlights: highlights),
        ),
      );
    } on DocumentException {
      rethrow;
    }
    try {
      await _store.writeBytes(path, bytes);
    } on StorageException catch (error) {
      throw DocumentStorageException(
        'save highlights',
        documentId: documentId,
        cause: error,
      );
    }
  }

  @override
  Future<void> delete(String documentId) async {
    final path = _pathForId(documentId);
    try {
      if (!await _store.exists(path)) {
        return;
      }
      await _store.delete(path);
    } on StorageException catch (error) {
      throw DocumentStorageException(
        'delete highlights',
        documentId: documentId,
        cause: error,
      );
    }
  }

  StoragePath _pathForId(String id) {
    return _directoryPath.child(_fileNameForId(id));
  }

  String _fileNameForId(String id) {
    if (id.trim().isEmpty) {
      throw InvalidDocumentIdException(id, 'must not be blank');
    }

    final List<int> bytes;
    try {
      bytes = utf8.encode(id);
    } on ArgumentError catch (error) {
      throw InvalidDocumentIdException(
        id,
        'must be valid Unicode: ${error.message}',
      );
    }
    if (utf8.decode(bytes) != id) {
      throw InvalidDocumentIdException(id, 'must be valid Unicode');
    }
    if (bytes.length > _maxIdUtf8Bytes) {
      throw InvalidDocumentIdException(
        id,
        'must not exceed $_maxIdUtf8Bytes UTF-8 bytes',
      );
    }

    final fileName = StringBuffer('highlights-');
    for (final byte in bytes) {
      fileName.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    fileName.write('.json');
    return fileName.toString();
  }
}
