import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/backup/domain/entities/backup_results.dart';
import 'package:stash_note/features/backup/domain/usecases/backup_use_cases.dart';
import 'package:stash_note/features/backup/presentation/controllers/backup_controller.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/reminder_fakes.dart';

void main() {
  late MockBackupRepository backups;
  late MockBackupFileGateway files;
  late BackupController controller;
  late List<String> messages;

  final preview = BackupPreview(
    path: '/cache/b.zip',
    createdAt: DateTime(2026, 12, 14, 22, 40),
    itemCount: 12,
    photoCount: 9,
    reminderCount: 1,
    duplicateItemCount: 2,
    duplicateReminderCount: 1,
  );

  setUpAll(() => registerFallbackValue(DuplicatePolicy.keepExisting));

  setUp(() {
    Get.testMode = true;
    backups = MockBackupRepository();
    files = MockBackupFileGateway();
    messages = [];
    when(() => backups.deleteBackupFile(any())).thenAnswer((_) async {});
    when(() => files.clearPickedFiles()).thenAnswer((_) async {});
    controller = Get.put(
      BackupController(
        exportBackup: ExportBackup(backups, files),
        chooseBackup: ChooseBackup(backups, files),
        restoreBackup: RestoreBackup(
          backups,
          files,
          MockItemRepository(),
          MockReminderRepository(),
        ),
        cancelRestore: CancelRestore(files),
      ),
    );
    controller.messages.listen(messages.add);
  });
  tearDown(Get.reset);

  Future<String?> lastMessage() async {
    await Future<void>.delayed(Duration.zero);
    return messages.isEmpty ? null : messages.last;
  }

  group('export', () {
    setUp(() {
      when(() => backups.createBackup()).thenAnswer(
        (_) async => const Success(
          BackupFile(
            path: '/tmp/b.zip',
            fileName: 'StashNote-backup.zip',
            itemCount: 12,
            photoCount: 8,
            missingPhotoCount: 1,
          ),
        ),
      );
    });

    test('success shows counts and missing photos', () async {
      when(() => files.saveBackupFile(any(), any()))
          .thenAnswer((_) async => const Success(true));
      final run = controller.exportBackup();
      expect(controller.task.value, BackupTask.exporting);
      await run;
      expect(controller.isBusy, isFalse);
      final outcome = controller.outcome.value!;
      expect(outcome.isSuccess, isTrue);
      expect(outcome.title, 'Backup saved');
      expect(
        outcome.details,
        'StashNote-backup.zip has 12 items and 8 photos. 1 photo couldn’t '
        'be found on this device and isn’t included.',
      );
      expect(await lastMessage(), 'Backup saved');
    });

    test('cancelled save only shows a message', () async {
      when(() => files.saveBackupFile(any(), any()))
          .thenAnswer((_) async => const Success(false));
      await controller.exportBackup();
      expect(controller.outcome.value, isNull);
      expect(await lastMessage(), 'Backup not saved');
    });

    test('failure is shown', () async {
      when(() => backups.createBackup())
          .thenAnswer((_) async => const Err(StorageFailure('Disk full.')));
      await controller.exportBackup();
      expect(controller.outcome.value!.isSuccess, isFalse);
      expect(controller.outcome.value!.details, 'Disk full.');
      expect(await lastMessage(), 'Backup failed');
    });
  });

  group('restore', () {
    test('an invalid file shows why', () async {
      when(() => files.pickBackupFile())
          .thenAnswer((_) async => const Success('/cache/x.zip'));
      when(() => backups.inspectBackup(any())).thenAnswer(
        (_) async => const Err(
          ValidationFailure('backup', 'This file isn’t a StashNote backup.'),
        ),
      );
      expect(await controller.chooseBackup(), isNull);
      expect(controller.outcome.value!.title, 'Can’t use this file');
    });

    test('describes the backup and its duplicates', () {
      final text = controller.describe(preview);
      expect(text, contains('12 items · 9 photos · 1 reminder'));
      expect(text, contains('2 items and 1 reminder are already on'));
      expect(
        controller.replaceWarning(preview),
        startsWith('2 items and 1 reminder on this device will be overwritten'),
      );
    });

    test('success shows a summary', () async {
      when(() => backups.restoreBackup(any(), any())).thenAnswer(
        (_) async => const Success(
          RestoreSummary(
            itemsAdded: 10,
            itemsSkipped: 2,
            remindersAdded: 1,
            photosRestored: 8,
            photosMissing: 1,
          ),
        ),
      );
      await controller.restore(preview, DuplicatePolicy.keepExisting);
      expect(controller.outcome.value!.title, 'Backup restored');
      expect(
        controller.outcome.value!.details,
        'Added 10 items. Kept 2 items already on this device. Restored 1 '
        'reminder. Restored 8 photos. 1 photo was missing from the backup; '
        'those items were restored without a photo.',
      );
      expect(await lastMessage(), 'Backup restored');
    });

    test('failure says nothing changed', () async {
      when(() => backups.restoreBackup(any(), any()))
          .thenAnswer((_) async => const Err(DatabaseFailure('Save failed.')));
      await controller.restore(preview, DuplicatePolicy.replaceExisting);
      expect(
        controller.outcome.value!.details,
        'Save failed. Nothing on this device was changed.',
      );
    });
  });
}
