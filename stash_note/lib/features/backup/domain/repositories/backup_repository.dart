import '../../../../core/error/result.dart';
import '../entities/backup_results.dart';

abstract interface class BackupRepository {
  /// Writes a backup of all data (and the photos that exist) to a
  /// temporary file.
  Future<Result<BackupFile>> createBackup();

  /// Removes a temporary backup file. Never fails.
  Future<void> deleteBackupFile(String path);

  /// Reads and validates the backup at [path] without changing anything.
  /// An invalid file is a `ValidationFailure` with a readable message.
  Future<Result<BackupPreview>> inspectBackup(String path);

  /// Restores the backup at [path] in one transaction: either everything
  /// is imported or nothing is.
  Future<Result<RestoreSummary>> restoreBackup(
    String path,
    DuplicatePolicy policy,
  );
}
