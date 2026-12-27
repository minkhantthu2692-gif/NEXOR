/// Typed failures raised by secure secret storage adapters.
sealed class SecretStorageException implements Exception {
  const SecretStorageException(this.message);

  final String message;

  @override
  String toString() => 'SecretStorageException: $message';
}

/// Raised when a secure storage adapter cannot complete an operation.
final class SecretStorageOperationException extends SecretStorageException {
  const SecretStorageOperationException(
    this.operation, {
    this.cause,
  }) : super(
          'Secret storage $operation failed'
          '${cause == null ? '' : ': $cause'}',
        );

  final String operation;
  final Object? cause;
}
