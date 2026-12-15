/// Typed exceptions thrown by data sources. Repositories catch these and
/// convert them into `Failure`s; they never reach the presentation layer.
sealed class AppException implements Exception {
  const AppException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() =>
      '$runtimeType: $message${cause == null ? '' : ' ($cause)'}';
}

/// A database operation failed.
final class LocalDatabaseException extends AppException {
  const LocalDatabaseException(super.message, [super.cause]);
}

/// A UNIQUE constraint was violated.
final class DuplicateEntryException extends AppException {
  const DuplicateEntryException(super.message, [super.cause]);
}

/// A FOREIGN KEY constraint was violated (referenced row missing or still
/// in use).
final class ReferenceException extends AppException {
  const ReferenceException(super.message, [super.cause]);
}

/// The requested row does not exist.
final class RecordNotFoundException extends AppException {
  const RecordNotFoundException(super.message, [super.cause]);
}

/// A file could not be read, written or deleted.
final class FileStorageException extends AppException {
  const FileStorageException(super.message, [super.cause]);
}
