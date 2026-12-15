import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/backup/domain/entities/backup_results.dart';
import 'package:stash_note/features/backup/domain/usecases/backup_use_cases.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/reminder_fakes.dart';

void main() {
  late MockBackupRepository backups;
  late MockBackupFileGateway files;

  const file = BackupFile(
    path: '/tmp/b.zip',
    fileName: 'b.zip',
    itemCount: 3,
    photoCount: 2,
    missingPhotoCount: 0,
  );
  final preview = BackupPreview(
    path: '/cache/b.zip',
    createdAt: DateTime(2026),
    itemCount: 3,
    photoCount: 2,
    reminderCount: 1,
    duplicateItemCount: 0,
    duplicateReminderCount: 0,
  );

  setUpAll(() => registerFallbackValue(DuplicatePolicy.keepExisting));

  setUp(() {
    backups = MockBackupRepository();
    files = MockBackupFileGateway();
    when(() => backups.deleteBackupFile(any())).thenAnswer((_) async {});
    when(() => files.clearPickedFiles()).thenAnswer((_) async {});
  });

  group('ExportBackup', () {
    late ExportBackup export;
    setUp(() {
      export = ExportBackup(backups, files);
      when(() => backups.createBackup())
          .thenAnswer((_) async => const Success(file));
    });

    test('saved: reports it and deletes the temporary file', () async {
      when(() => files.saveBackupFile(any(), any()))
          .thenAnswer((_) async => const Success(true));
      final result = await export();
      expect(
        result,
        isA<Success<ExportReport>>().having(
          (s) => s.value.saved,
          'saved',
          true,
        ),
      );
      verify(() => files.saveBackupFile('/tmp/b.zip', 'b.zip')).called(1);
      verify(() => backups.deleteBackupFile('/tmp/b.zip')).called(1);
    });

    test('cancelled or failed saves still delete the file', () async {
      when(() => files.saveBackupFile(any(), any()))
          .thenAnswer((_) async => const Success(false));
      expect((await export() as Success<ExportReport>).value.saved, isFalse);
      when(() => files.saveBackupFile(any(), any()))
          .thenAnswer((_) async => const Err(StorageFailure('no')));
      expect(await export(), isA<Err<ExportReport>>());
      verify(() => backups.deleteBackupFile('/tmp/b.zip')).called(2);
    });

    test('a failed backup never opens the save dialog', () async {
      when(() => backups.createBackup())
          .thenAnswer((_) async => const Err(DatabaseFailure()));
      expect(await export(), isA<Err<ExportReport>>());
      verifyNever(() => files.saveBackupFile(any(), any()));
    });
  });

  group('ChooseBackup', () {
    late ChooseBackup choose;
    setUp(() => choose = ChooseBackup(backups, files));

    test('cancelled pick', () async {
      when(() => files.pickBackupFile())
          .thenAnswer((_) async => const Success(null));
      expect(await choose(), isA<Success<BackupPreview?>>());
      verifyNever(() => backups.inspectBackup(any()));
    });

    test('valid file returns its preview', () async {
      when(() => files.pickBackupFile())
          .thenAnswer((_) async => const Success('/cache/b.zip'));
      when(() => backups.inspectBackup('/cache/b.zip'))
          .thenAnswer((_) async => Success(preview));
      final result = await choose() as Success<BackupPreview?>;
      expect(result.value, preview);
      verifyNever(() => files.clearPickedFiles());
    });

    test('invalid file is reported and its copy removed', () async {
      when(() => files.pickBackupFile())
          .thenAnswer((_) async => const Success('/cache/x.zip'));
      when(
        () => backups.inspectBackup(any()),
      ).thenAnswer((_) async => const Err(ValidationFailure('backup', 'bad')));
      expect(await choose(), isA<Err<BackupPreview?>>());
      verify(() => files.clearPickedFiles()).called(1);
    });
  });

  group('RestoreBackup', () {
    late MockItemRepository items;
    late MockReminderRepository reminders;
    late RestoreBackup restore;

    setUp(() {
      items = MockItemRepository();
      reminders = MockReminderRepository();
      restore = RestoreBackup(backups, files, items, reminders);
    });

    test('success refreshes items and reminders', () async {
      when(
        () => backups.restoreBackup(any(), any()),
      ).thenAnswer((_) async => const Success(RestoreSummary(itemsAdded: 3)));
      await restore(
        RestoreBackupParams(preview, DuplicatePolicy.replaceExisting),
      );
      verify(
        () => backups.restoreBackup(
          '/cache/b.zip',
          DuplicatePolicy.replaceExisting,
        ),
      ).called(1);
      verify(() => items.notifyExternalChange()).called(1);
      verify(() => reminders.notifyExternalChange()).called(1);
      verify(() => files.clearPickedFiles()).called(1);
    });

    test('failure notifies nobody but still cleans up', () async {
      when(() => backups.restoreBackup(any(), any()))
          .thenAnswer((_) async => const Err(DatabaseFailure()));
      await restore(RestoreBackupParams(preview, DuplicatePolicy.keepExisting));
      verifyNever(() => items.notifyExternalChange());
      verifyNever(() => reminders.notifyExternalChange());
      verify(() => files.clearPickedFiles()).called(1);
    });
  });
}
