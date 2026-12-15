import '../../../../core/error/result.dart';

/// The system's file dialogs: where the user saves and picks backup
/// files. Files stay where the user puts them — nothing is uploaded.
abstract interface class BackupFileGateway {
  /// Lets the user save the file at [path] as [fileName]. `true` when
  /// saved, `false` when cancelled.
  Future<Result<bool>> saveBackupFile(String path, String fileName);

  /// Lets the user pick a backup file; returns a readable local copy's
  /// path, or `null` when cancelled.
  Future<Result<String?>> pickBackupFile();

  /// Deletes local copies made by [pickBackupFile]. Never fails.
  Future<void> clearPickedFiles();
}
