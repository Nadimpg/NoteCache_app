import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/theme/app_theme.dart';
import 'package:stash_note/features/backup/domain/entities/backup_results.dart';
import 'package:stash_note/features/backup/domain/usecases/backup_use_cases.dart';
import 'package:stash_note/features/backup/presentation/controllers/backup_controller.dart';
import 'package:stash_note/features/backup/presentation/pages/backup_page.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/reminder_fakes.dart';

void main() {
  late MockBackupRepository backups;
  late MockBackupFileGateway files;
  late Completer<Result<BackupPreview>> inspection;

  setUp(() {
    Get.testMode = true;
    backups = MockBackupRepository();
    files = MockBackupFileGateway();
    when(() => files.pickBackupFile())
        .thenAnswer((_) async => const Success('/cache/b.zip'));
    when(() => files.clearPickedFiles()).thenAnswer((_) async {});
    when(() => backups.inspectBackup(any()))
        .thenAnswer((_) => inspection.future);
    Get.put(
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
  });
  tearDown(Get.reset);

  Future<void> pumpPage(WidgetTester t) async {
    t.view.physicalSize = const Size(420, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      GetMaterialApp(
        home: const Scaffold(body: Text('Settings')),
        builder: (context, child) => Localizations.override(
          context: context,
          delegates: GlobalMaterialLocalizations.delegates,
          child: Theme(
            data: AppTheme.light,
            child: ScaffoldMessenger(child: child!),
          ),
        ),
      ),
    );
    Get.to<void>(() => const BackupPage());
    await t.pumpAndSettle();
  }

  testWidgets('Back is blocked while a picked backup is being checked', (
    t,
  ) async {
    // Created inside the test's fake-async zone so pumping completes it.
    inspection = Completer();
    await pumpPage(t);
    await t.tap(find.text('Choose backup file'));
    await t.pump();
    expect(Get.find<BackupController>().task.value, BackupTask.checking);

    await t.binding.handlePopRoute();
    // A spinner is running, so pump a fixed time instead of settling.
    await t.pump(const Duration(seconds: 1));
    // The popped page can linger while its spinner runs, so ask the
    // navigator whether the page is still on the stack.
    expect(Get.currentRoute, '/BackupPage', reason: 'still checking');

    inspection.complete(
      Success(
        BackupPreview(
          path: '/cache/b.zip',
          createdAt: DateTime(2026, 12, 14),
          itemCount: 1,
          photoCount: 0,
          reminderCount: 0,
          duplicateItemCount: 0,
          duplicateReminderCount: 0,
        ),
      ),
    );
    await t.pumpAndSettle();
    // The restore dialog; cancelling it clears the picked copy.
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    verify(() => files.clearPickedFiles()).called(1);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(BackupPage), findsNothing, reason: 'idle again');
  });
}
