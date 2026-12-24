import 'dart:typed_data';

import '../../errors/storage_exceptions.dart';
import '../file_store.dart';
import '../storage_path.dart';

/// In-memory [FileStore] test double.
///
/// Not intended for production persistence; data is lost when the instance is
/// discarded. Writes are all-or-nothing because the incoming stream is fully
/// buffered before replacing an existing file.
final class InMemoryFileStore implements FileStore {
  final Map<String, List<int>> _files = <String, List<int>>{};

  @override
  Future<bool> exists(StoragePath path) async {
    return _files.containsKey(path.value);
  }

  @override
  Future<List<String>> list(StoragePath directory) async {
    final prefix = '${directory.value}/';
    final names = <String>{};

    for (final key in _files.keys) {
      if (!key.startsWith(prefix)) {
        continue;
      }
      final remainder = key.substring(prefix.length);
      if (!remainder.contains('/')) {
        names.add(remainder);
      }
    }

    final sorted = names.toList()..sort();
    return List<String>.unmodifiable(sorted);
  }

  @override
  Stream<List<int>> read(StoragePath path) async* {
    final data = _files[path.value];
    if (data == null) {
      throw StorageNotFoundException(path.value);
    }
    yield List<int>.unmodifiable(data);
  }

  @override
  Future<void> write(StoragePath path, Stream<List<int>> bytes) async {
    final builder = BytesBuilder(copy: true);
    await for (final chunk in bytes) {
      if (chunk.isNotEmpty) {
        builder.add(chunk);
      }
    }
    _files[path.value] = List<int>.unmodifiable(builder.takeBytes());
  }

  @override
  Future<void> delete(StoragePath path) async {
    if (_files.remove(path.value) == null) {
      throw StorageNotFoundException(path.value);
    }
  }
}
