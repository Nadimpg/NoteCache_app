import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/state/ui_message_mixin.dart';
import '../../domain/entities/backup_results.dart';
import '../../domain/usecases/backup_use_cases.dart';

/// What the backup screen is busy with.
enum BackupTask { exporting, checking, restoring }

/// The result shown on the backup screen after an operation.
class BackupOutcome {
  const BackupOutcome({
    required this.isSuccess,
    required this.title,
    required this.details,
  });

  final bool isSuccess;
  final String title;
  final String details;
}

String _count(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : (many ?? '${one}s')}';

/// Backup & restore screen.
class BackupController extends GetxController with UiMessageMixin {
  BackupController({
    required this._exportBackup,
    required this._chooseBackup,
    required this._restoreBackup,
    required this._cancelRestore,
  });

  final ExportBackup _exportBackup;
  final ChooseBackup _chooseBackup;
  final RestoreBackup _restoreBackup;
  final CancelRestore _cancelRestore;

  final task = Rxn<BackupTask>();
  final outcome = Rxn<BackupOutcome>();

  bool get isBusy => task.value != null;

  Future<void> exportBackup() async {
    if (isBusy) return;
    task.value = BackupTask.exporting;
    final result = await _exportBackup();
    task.value = null;
    switch (result) {
      case Success(value: ExportReport(saved: false)):
        showMessage('Backup not saved');
      case Success(value: ExportReport(:final file)):
        final missing = file.missingPhotoCount;
        outcome.value = BackupOutcome(
          isSuccess: true,
          title: 'Backup saved',
          details: [
            '${file.fileName} has ${_count(file.itemCount, 'item')} and '
                '${_count(file.photoCount, 'photo')}.',
            if (missing > 0)
              '${_count(missing, 'photo')} couldn’t be found on this device '
                  'and ${missing == 1 ? 'isn’t' : 'aren’t'} included.',
          ].join(' '),
        );
        showMessage('Backup saved');
      case Err(:final failure):
        outcome.value = BackupOutcome(
          isSuccess: false,
          title: 'Backup failed',
          details: failure.message,
        );
        showMessage('Backup failed');
    }
  }

  /// Lets the user pick a backup and checks it. Returns what it contains,
  /// or `null` (cancelled or invalid; an invalid file is reported).
  Future<BackupPreview?> chooseBackup() async {
    if (isBusy) return null;
    task.value = BackupTask.checking;
    final result = await _chooseBackup();
    task.value = null;
    switch (result) {
      case Success(:final value):
        return value;
      case Err(:final failure):
        outcome.value = BackupOutcome(
          isSuccess: false,
          title: failure is ValidationFailure
              ? 'Can’t use this file'
              : 'Couldn’t open the backup',
          details: failure.message,
        );
        return null;
    }
  }

  /// "Made on …" plus counts, for the confirmation dialog.
  String describe(BackupPreview preview) {
    final made = DateFormat.yMMMEd().add_jm().format(preview.createdAt);
    final lines = [
      'Made on $made',
      '${_count(preview.itemCount, 'item')} · '
          '${_count(preview.photoCount, 'photo')} · '
          '${_count(preview.reminderCount, 'reminder')}',
    ];
    if (preview.hasDuplicates) {
      final parts = [
        if (preview.duplicateItemCount > 0)
          _count(preview.duplicateItemCount, 'item'),
        if (preview.duplicateReminderCount > 0)
          _count(preview.duplicateReminderCount, 'reminder'),
      ];
      final total = preview.duplicateItemCount + preview.duplicateReminderCount;
      lines.add(
        '${parts.join(' and ')} ${total == 1 ? 'is' : 'are'} already on '
        'this device. Keep this device’s version, or replace it with the '
        'backup’s?',
      );
    }
    return lines.join('\n');
  }

  /// Warning shown before records are overwritten.
  String replaceWarning(BackupPreview preview) {
    final parts = [
      if (preview.duplicateItemCount > 0)
        _count(preview.duplicateItemCount, 'item'),
      if (preview.duplicateReminderCount > 0)
        _count(preview.duplicateReminderCount, 'reminder'),
    ];
    return '${parts.join(' and ')} on this device will be overwritten with '
        'the backup’s version, including photos. This can’t be undone.';
  }

  Future<void> restore(BackupPreview preview, DuplicatePolicy policy) async {
    if (isBusy) return;
    task.value = BackupTask.restoring;
    final result = await _restoreBackup(RestoreBackupParams(preview, policy));
    task.value = null;
    switch (result) {
      case Success(value: final s):
        outcome.value = BackupOutcome(
          isSuccess: true,
          title: 'Backup restored',
          details: summarize(s),
        );
        showMessage('Backup restored');
      case Err(:final failure):
        outcome.value = BackupOutcome(
          isSuccess: false,
          title: 'Restore failed',
          details: '${failure.message} Nothing on this device was changed.',
        );
        showMessage('Restore failed');
    }
  }

  /// The user backed out after choosing a file.
  Future<void> cancelRestore() => _cancelRestore();

  static String summarize(RestoreSummary s) => [
    if (s.itemsAdded > 0) 'Added ${_count(s.itemsAdded, 'item')}.',
    if (s.itemsReplaced > 0) 'Replaced ${_count(s.itemsReplaced, 'item')}.',
    if (s.itemsSkipped > 0)
      'Kept ${_count(s.itemsSkipped, 'item')} already on this device.',
    if (s.itemsAdded + s.itemsReplaced + s.itemsSkipped == 0)
      'The backup had no items.',
    if (s.remindersAdded > 0)
      'Restored ${_count(s.remindersAdded, 'reminder')}.',
    if (s.photosRestored > 0) 'Restored ${_count(s.photosRestored, 'photo')}.',
    if (s.photosMissing > 0)
      '${_count(s.photosMissing, 'photo')} ${s.photosMissing == 1 ? 'was' : 'were'} missing '
          'from the backup; those items were restored without a photo.',
  ].join(' ');
}
