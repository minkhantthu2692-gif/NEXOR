import 'dart:typed_data';

import '../errors/storage_exceptions.dart';
import 'storage_path.dart';

/// Contract for app-managed binary file storage.
///
/// Paths are relative to an adapter-defined app-managed root. Implementations
/// create missing parent directories on [write], replace existing files, and
/// should write atomically where the platform permits so a failed write does
/// not corrupt previously stored data.
abstract interface class FileStore {
  /// Returns whether a file exists at [path].
  Future<bool> exists(StoragePath path);

  /// Reads [path] as a chunked byte stream.
  ///
  /// Throws [StorageNotFoundException] if the file does not exist.
  Stream<List<int>> read(StoragePath path);

  /// Writes [bytes] to [path], replacing any existing file.
  ///
  /// If the stream fails, any previously stored file must remain intact.
  Future<void> write(StoragePath path, Stream<List<int>> bytes);

  /// Deletes the file at [path].
  ///
  /// Throws [StorageNotFoundException] if the file does not exist.
  Future<void> delete(StoragePath path);

  /// Lists sorted file names directly inside [directory].
  ///
  /// Missing directories and deeper descendants are not included in the
  /// result.
  Future<List<String>> list(StoragePath directory);
}

extension FileStoreBytes on FileStore {
  /// Reads the complete file at [path] into memory.
  ///
  /// Prefer [FileStore.read] for large documents.
  Future<Uint8List> readBytes(StoragePath path) async {
    final builder = BytesBuilder(copy: true);
    await for (final chunk in read(path)) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  /// Writes an in-memory byte list to [path].
  ///
  /// Prefer [FileStore.write] with a stream for large documents.
  Future<void> writeBytes(StoragePath path, List<int> bytes) {
    return write(path, Stream<List<int>>.value(List<int>.from(bytes)));
  }
}
