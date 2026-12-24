import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/errors/storage_exceptions.dart';
import '../../core/storage/file_store.dart';
import '../../core/storage/storage_path.dart';

/// Resolves the app-managed root directory used by [FileSystemFileStore].
typedef RootDirectoryResolver = Future<Directory> Function();

/// [FileStore] backed by files under an app-private root directory.
///
/// The default root is [getApplicationSupportDirectory], which is the app's
/// private files directory (`Context.getFilesDir`) on Android. Paths are
/// resolved beneath that root using the already validated [StoragePath]
/// segments. Writes stream into a staging directory and atomically rename into
/// place, so a failed write leaves any previous file intact. Do not store
/// secrets here; the directory is app-private but unencrypted.
final class FileSystemFileStore implements FileStore {
  FileSystemFileStore({RootDirectoryResolver? rootDirectoryResolver})
      : _rootDirectoryResolver =
            rootDirectoryResolver ?? getApplicationSupportDirectory;

  static const String _stagingDirectoryName = '.nexor-tmp';
  static int _tempSequence = 0;

  final RootDirectoryResolver _rootDirectoryResolver;
  Directory? _cachedRootDirectory;

  @override
  Future<bool> exists(StoragePath path) async {
    final file = await _fileFor(path);
    try {
      final type = await FileSystemEntity.type(file.path, followLinks: false);
      return type == FileSystemEntityType.file;
    } on FileSystemException catch (error) {
      throw StorageIoException('exists', path: path.value, cause: error);
    }
  }

  @override
  Stream<List<int>> read(StoragePath path) async* {
    final file = await _fileFor(path);
    try {
      final type = await FileSystemEntity.type(file.path, followLinks: false);
      if (type != FileSystemEntityType.file) {
        throw StorageNotFoundException(path.value);
      }
      await for (final chunk in file.openRead()) {
        yield chunk;
      }
    } on PathNotFoundException {
      throw StorageNotFoundException(path.value);
    } on FileSystemException catch (error) {
      throw StorageIoException('read', path: path.value, cause: error);
    }
  }

  @override
  Future<void> write(StoragePath path, Stream<List<int>> bytes) async {
    final root = await _rootDirectory();
    final target = File(_resolvePath(root.path, path.segments));
    final staging = Directory(
      _resolvePath(root.path, const [_stagingDirectoryName]),
    );
    final tempFile = File(
      _resolvePath(staging.path, [_nextTempFileName()]),
    );
    try {
      await target.parent.create(recursive: true);
      await staging.create(recursive: true);

      final sink = tempFile.openWrite();
      Object? failure;
      StackTrace? failureStackTrace;
      try {
        await sink.addStream(bytes);
        await sink.flush();
      } catch (error, stackTrace) {
        failure = error;
        failureStackTrace = stackTrace;
      }
      try {
        await sink.close();
      } catch (error, stackTrace) {
        failure ??= error;
        failureStackTrace ??= stackTrace;
      }
      if (failure != null) {
        Error.throwWithStackTrace(failure, failureStackTrace!);
      }

      await tempFile.rename(target.path);
    } on FileSystemException catch (error) {
      await _deleteIfExists(tempFile);
      throw StorageIoException('write', path: path.value, cause: error);
    } catch (_) {
      await _deleteIfExists(tempFile);
      rethrow;
    }
  }

  @override
  Future<void> delete(StoragePath path) async {
    final file = await _fileFor(path);
    try {
      final type = await FileSystemEntity.type(file.path, followLinks: false);
      if (type != FileSystemEntityType.file) {
        throw StorageNotFoundException(path.value);
      }
      await file.delete();
    } on PathNotFoundException {
      throw StorageNotFoundException(path.value);
    } on FileSystemException catch (error) {
      throw StorageIoException('delete', path: path.value, cause: error);
    }
  }

  @override
  Future<List<String>> list(StoragePath directory) async {
    final root = await _rootDirectory();
    final handle = Directory(_resolvePath(root.path, directory.segments));
    try {
      final type = await FileSystemEntity.type(
        handle.path,
        followLinks: false,
      );
      if (type != FileSystemEntityType.directory) {
        return const <String>[];
      }
      final prefix = handle.path.endsWith(Platform.pathSeparator)
          ? handle.path
          : '${handle.path}${Platform.pathSeparator}';
      final names = <String>[];
      await for (final entity in handle.list(followLinks: false)) {
        if (entity is File) {
          names.add(entity.path.substring(prefix.length));
        }
      }
      names.sort();
      return List<String>.unmodifiable(names);
    } on FileSystemException catch (error) {
      throw StorageIoException('list', path: directory.value, cause: error);
    }
  }

  Future<Directory> _rootDirectory() async {
    final cached = _cachedRootDirectory;
    if (cached != null) {
      return cached;
    }
    try {
      final directory = await _rootDirectoryResolver();
      _cachedRootDirectory = directory;
      return directory;
    } catch (error) {
      throw StorageIoException('resolve root', cause: error);
    }
  }

  Future<File> _fileFor(StoragePath path) async {
    final root = await _rootDirectory();
    return File(_resolvePath(root.path, path.segments));
  }

  Future<void> _deleteIfExists(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      return;
    }
  }

  static String _resolvePath(String rootPath, List<String> segments) {
    final separator = Platform.pathSeparator;
    final base = rootPath.endsWith(separator)
        ? rootPath.substring(0, rootPath.length - 1)
        : rootPath;
    return '$base$separator${segments.join(separator)}';
  }

  static String _nextTempFileName() {
    final sequence = _tempSequence++;
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    return '$timestamp-$sequence.tmp';
  }
}
