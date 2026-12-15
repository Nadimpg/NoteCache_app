import '../../../../core/error/result.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../reminders/domain/repositories/reminder_repository.dart';
import '../entities/backup_results.dart';
import '../repositories/backup_file_gateway.dart';
import '../repositories/backup_repository.dart';

/// Creates a backup file and lets the user save it. The temporary file is
/// always removed afterwards.
class ExportBackup {
  const ExportBackup(this._backups, this._files);

  final BackupRepository _backups;
  final BackupFileGateway _files;

  Future<Result<ExportReport>> call() async {
    final BackupFile file;
    switch (await _backups.createBackup()) {
      case Success(:final value):
        file = value;
      case Err(:final failure):
        return Err(failure);
    }
    try {
      return switch (await _files.saveBackupFile(file.path, file.fileName)) {
        Success(:final value) => Success(
          ExportReport(file: file, saved: value),
        ),
        Err(:final failure) => Err(failure),
      };
    } finally {
      await _backups.deleteBackupFile(file.path);
    }
  }
}

/// Lets the user pick a backup and checks it. `Success(null)` when the
/// user cancelled.
class ChooseBackup {
  const ChooseBackup(this._backups, this._files);

  final BackupRepository _backups;
  final BackupFileGateway _files;

  Future<Result<BackupPreview?>> call() async {
    switch (await _files.pickBackupFile()) {
      case Success(value: null):
        return const Success(null);
      case Success(value: final String path):
        final result = await _backups.inspectBackup(path);
        if (result is Err) await _files.clearPickedFiles();
        return switch (result) {
          Success(:final value) => Success(value),
          Err(:final failure) => Err(failure),
        };
      case Err(:final failure):
        return Err(failure);
    }
  }
}

class RestoreBackupParams {
  const RestoreBackupParams(this.preview, this.policy);

  final BackupPreview preview;
  final DuplicatePolicy policy;
}

/// Restores a checked backup, then tells the rest of the app that items
/// and reminders changed (lists reload, notifications resync).
class RestoreBackup {
  const RestoreBackup(this._backups, this._files, this._items, this._reminders);

  final BackupRepository _backups;
  final BackupFileGateway _files;
  final ItemRepository _items;
  final ReminderRepository _reminders;

  Future<Result<RestoreSummary>> call(RestoreBackupParams params) async {
    final result = await _backups.restoreBackup(
      params.preview.path,
      params.policy,
    );
    await _files.clearPickedFiles();
    if (result is Success) {
      _items.notifyExternalChange();
      _reminders.notifyExternalChange();
    }
    return result;
  }
}

/// Discards a picked backup the user decided not to restore.
class CancelRestore {
  const CancelRestore(this._files);

  final BackupFileGateway _files;

  Future<void> call() => _files.clearPickedFiles();
}
