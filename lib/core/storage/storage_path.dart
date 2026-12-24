import '../errors/storage_exceptions.dart';

/// A validated, relative, forward-slash storage path owned by NEXOR.
///
/// Paths never begin with `/`, never contain empty, `.` or `..` segments, and
/// never contain backslashes or NUL characters. This prevents path traversal
/// when adapters translate the path into app-managed directories or platform
/// file APIs.
final class StoragePath {
  const StoragePath._(this.value, this.segments);

  /// Parses [raw] into a validated path or throws
  /// [InvalidStoragePathException].
  factory StoragePath.parse(String raw) {
    if (raw.isEmpty) {
      throw const InvalidStoragePathException('', 'path must not be empty');
    }
    if (raw.contains('\u0000')) {
      throw InvalidStoragePathException(raw, 'path must not contain NUL');
    }
    if (raw.contains('\\')) {
      throw InvalidStoragePathException(
        raw,
        'path must use forward slashes only',
      );
    }
    if (raw.startsWith('/')) {
      throw InvalidStoragePathException(raw, 'path must be relative');
    }
    if (raw.endsWith('/')) {
      throw InvalidStoragePathException(
        raw,
        'path must not end with a separator',
      );
    }

    final parts = raw.split('/');
    for (final part in parts) {
      if (part.isEmpty) {
        throw InvalidStoragePathException(
          raw,
          'path must not contain empty segments',
        );
      }
      if (part == '.' || part == '..') {
        throw InvalidStoragePathException(
          raw,
          'path must not contain "." or ".." segments',
        );
      }
    }

    return StoragePath._(raw, List<String>.unmodifiable(parts));
  }

  /// The normalized forward-slash path string.
  final String value;

  /// Individual path segments from root to leaf.
  final List<String> segments;

  /// The final segment (file or directory name).
  String get name => segments.last;

  /// Returns a child path below this path, validating [segment].
  StoragePath child(String segment) => StoragePath.parse('$value/$segment');

  @override
  bool operator ==(Object other) {
    return other is StoragePath && other.value == value;
  }

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
