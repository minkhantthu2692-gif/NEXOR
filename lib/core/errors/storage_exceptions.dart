/// Typed failures raised by local storage contracts and adapters.
sealed class StorageException implements Exception {
  const StorageException(this.message);

  final String message;

  @override
  String toString() => 'StorageException: $message';
}

/// Raised when a storage path is absolute, empty, or attempts traversal.
final class InvalidStoragePathException extends StorageException {
  const InvalidStoragePathException(this.rawPath, this.reason)
      : super('Invalid storage path "$rawPath": $reason');

  final String rawPath;
  final String reason;
}

/// Raised when a requested file path does not exist in a file storage adapter.
final class StorageNotFoundException extends StorageException {
  const StorageNotFoundException(this.path)
      : super('Storage entry not found: "$path"');

  final String path;
}

/// Raised when a storage adapter fails to perform an underlying I/O operation.
final class StorageIoException extends StorageException {
  const StorageIoException(this.operation, {this.path, this.cause})
      : super(
          'Storage $operation failed'
          '${path == null ? '' : ' for "$path"'}'
          '${cause == null ? '' : ': $cause'}',
        );

  final String operation;
  final String? path;
  final Object? cause;
}
