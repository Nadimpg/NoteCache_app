import '../services/logger_service.dart';
import 'exceptions.dart';
import 'failures.dart';
import 'result.dart';

/// Runs a repository operation and converts data-layer exceptions into
/// `Failure`s, so repositories never throw.
///
/// [conflictMessage] is shown for duplicate/reference conflicts.
Future<Result<T>> guard<T>(
  Future<T> Function() action, {
  required LoggerService logger,
  String conflictMessage = 'This conflicts with something you already saved.',
}) async {
  try {
    return Success(await action());
  } on RecordNotFoundException {
    return const Err(NotFoundFailure());
  } on DuplicateEntryException {
    return Err(ConflictFailure(conflictMessage));
  } on ReferenceException {
    return Err(ConflictFailure(conflictMessage));
  } on FileStorageException catch (e, s) {
    logger.error('File storage operation failed', e, s);
    return const Err(StorageFailure());
  } on LocalDatabaseException catch (e, s) {
    logger.error('Database operation failed', e, s);
    return const Err(DatabaseFailure());
  } catch (e, s) {
    logger.error('Unexpected repository error', e, s);
    return const Err(UnexpectedFailure());
  }
}
