import 'dart:convert';
import 'dart:typed_data';

import '../../../core/errors/storage_exceptions.dart';
import '../../../core/storage/file_store.dart';
import '../../../core/storage/storage_path.dart';
import '../domain/document.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_repository.dart';
import 'document_json_codec.dart';

final class FileStoreDocumentRepository implements DocumentRepository {
  FileStoreDocumentRepository(
    this._store, {
    DocumentJsonCodec codec = const DocumentJsonCodec(),
  }) : _codec = codec;

  static const int _maxIdUtf8Bytes = 120;
  static final StoragePath _directoryPath = StoragePath.parse('documents');
  static final RegExp _fileNamePattern = RegExp(
    r'^doc-((?:[0-9a-f]{2})+)\.json$',
  );

  final FileStore _store;
  final DocumentJsonCodec _codec;

  @override
  Future<void> create(Document document) async {
    final path = _pathForId(document.id);
    try {
      if (await _store.exists(path)) {
        throw DocumentAlreadyExistsException(document.id);
      }
      await _store.writeBytes(path, _encodeDocument(document));
    } on DocumentException {
      rethrow;
    } on StorageException catch (error) {
      throw DocumentStorageException(
        'create',
        documentId: document.id,
        cause: error,
      );
    }
  }

  @override
  Future<Document> read(String id) async {
    final path = _pathForId(id);
    final bytes = await _readBytes(
      path,
      documentId: id,
      operation: 'read',
      missingMeansNotFound: true,
    );
    return _decodeDocument(bytes, expectedId: id, operation: 'read');
  }

  @override
  Future<void> update(Document document) async {
    final path = _pathForId(document.id);
    try {
      if (!await _store.exists(path)) {
        throw DocumentNotFoundException(document.id);
      }
      await _store.writeBytes(path, _encodeDocument(document));
    } on DocumentException {
      rethrow;
    } on StorageException catch (error) {
      throw DocumentStorageException(
        'update',
        documentId: document.id,
        cause: error,
      );
    }
  }

  @override
  Future<void> delete(String id) async {
    final path = _pathForId(id);
    try {
      await _store.delete(path);
    } on StorageNotFoundException {
      throw DocumentNotFoundException(id);
    } on StorageException catch (error) {
      throw DocumentStorageException('delete', documentId: id, cause: error);
    }
  }

  @override
  Future<List<Document>> list() async {
    final List<String> names;
    try {
      names = await _store.list(_directoryPath);
    } on StorageException catch (error) {
      throw DocumentStorageException('list', cause: error);
    }

    final documents = <Document>[];
    for (final name in names) {
      final id = _idFromFileName(name);
      if (id == null) {
        continue;
      }
      final path = _directoryPath.child(name);
      final bytes = await _readBytes(
        path,
        documentId: id,
        operation: 'list',
        missingMeansNotFound: false,
      );
      documents.add(
        _decodeDocument(bytes, expectedId: id, operation: 'list'),
      );
    }
    documents.sort((a, b) => a.id.compareTo(b.id));
    return List<Document>.unmodifiable(documents);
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

    final fileName = StringBuffer('doc-');
    for (final byte in bytes) {
      fileName.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    fileName.write('.json');
    return fileName.toString();
  }

  String? _idFromFileName(String name) {
    final match = _fileNamePattern.firstMatch(name);
    if (match == null) {
      return null;
    }
    final hex = match.group(1)!;
    if (hex.length ~/ 2 > _maxIdUtf8Bytes) {
      return null;
    }

    final bytes = <int>[
      for (var index = 0; index < hex.length; index += 2)
        int.parse(hex.substring(index, index + 2), radix: 16),
    ];
    final String id;
    try {
      id = utf8.decode(bytes);
    } on FormatException {
      return null;
    }
    if (id.trim().isEmpty) {
      return null;
    }
    return id;
  }

  Uint8List _encodeDocument(Document document) {
    return Uint8List.fromList(utf8.encode(_codec.encode(document)));
  }

  Future<Uint8List> _readBytes(
    StoragePath path, {
    required String documentId,
    required String operation,
    required bool missingMeansNotFound,
  }) async {
    try {
      return await _store.readBytes(path);
    } on StorageNotFoundException catch (error) {
      if (missingMeansNotFound) {
        throw DocumentNotFoundException(documentId);
      }
      throw DocumentStorageException(
        operation,
        documentId: documentId,
        cause: error,
      );
    } on StorageException catch (error) {
      throw DocumentStorageException(
        operation,
        documentId: documentId,
        cause: error,
      );
    }
  }

  Document _decodeDocument(
    Uint8List bytes, {
    required String expectedId,
    required String operation,
  }) {
    final String raw;
    try {
      raw = utf8.decode(bytes);
    } on FormatException catch (error) {
      throw DocumentStorageException(
        operation,
        documentId: expectedId,
        cause: error,
      );
    }

    final Document document;
    try {
      document = _codec.decode(raw);
    } on UnsupportedDocumentSchemaException {
      rethrow;
    } on DocumentException catch (error) {
      throw DocumentStorageException(
        operation,
        documentId: expectedId,
        cause: error,
      );
    }

    if (document.id != expectedId) {
      throw DocumentStorageException(
        operation,
        documentId: expectedId,
        cause: InvalidDocumentException(
          'stored document id "${document.id}" does not match '
          'file id "$expectedId"',
        ),
      );
    }
    return document;
  }
}
