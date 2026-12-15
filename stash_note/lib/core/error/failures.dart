/// Expected, user-presentable failures returned by repositories and use
/// cases inside a `Result`. [message] is safe to show to the user.
sealed class Failure {
  const Failure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// The local database could not complete an operation.
final class DatabaseFailure extends Failure {
  const DatabaseFailure([
    super.message = 'Something went wrong while saving or loading your data.',
  ]);
}

/// A file (e.g. a photo) could not be read or written.
final class StorageFailure extends Failure {
  const StorageFailure([
    super.message =
        'The photo couldn’t be saved. Check your free storage and try again.',
  ]);
}

/// User input broke a business rule. [field] names the input at fault.
final class ValidationFailure extends Failure {
  const ValidationFailure(this.field, super.message);

  final String field;
}

/// The requested record does not exist (any more).
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'This item no longer exists.']);
}

/// The operation conflicts with existing data (duplicate name, missing
/// related record, …).
final class ConflictFailure extends Failure {
  const ConflictFailure(super.message);
}

/// Anything not anticipated. Logged with details; the user sees a generic
/// message.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([
    super.message = 'Something unexpected happened. Please try again.',
  ]);
}
