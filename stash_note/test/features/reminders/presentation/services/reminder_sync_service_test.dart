import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/features/reminders/domain/entities/scheduled_notification.dart';
import 'package:stash_note/features/reminders/domain/usecases/sync_reminders.dart';
import 'package:stash_note/features/reminders/presentation/services/reminder_sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late int syncCount;
  late List<Completer<Result<SyncResult>>> pendingSyncs;
  late StreamController<void> trigger;
  late StreamController<NotificationTap> taps;
  late List<NotificationTap> opened;
  late ReminderSyncService service;

  setUp(() {
    syncCount = 0;
    pendingSyncs = [];
    trigger = StreamController<void>.broadcast();
    taps = StreamController<NotificationTap>.broadcast();
    opened = [];
    service = ReminderSyncService(
      sync: () {
        syncCount++;
        final completer = Completer<Result<SyncResult>>();
        pendingSyncs.add(completer);
        return completer.future;
      },
      triggers: [trigger.stream],
      taps: taps.stream,
      launchTap: () async => null,
      logger: const LoggerService(),
      open: opened.add,
    );
  });

  tearDown(() async {
    await trigger.close();
    await taps.close();
  });

  void finishSync() =>
      pendingSyncs.removeAt(0).complete(const Success(SyncResult()));

  test('requests during a running sync coalesce into one more', () async {
    final first = service.requestSync();
    expect(syncCount, 1);

    // Three changes while syncing → one follow-up, not three.
    final second = service.requestSync();
    unawaited(service.requestSync());
    unawaited(service.requestSync());
    expect(syncCount, 1);

    finishSync();
    await pumpEventQueue();
    expect(syncCount, 2);

    finishSync();
    await Future.wait([first, second]);
    expect(syncCount, 2);

    // Idle again: a new request runs a new sync.
    unawaited(service.requestSync());
    expect(syncCount, 3);
    finishSync();
  });

  test('a failed sync does not block later syncs', () async {
    final first = service.requestSync();
    pendingSyncs.removeAt(0).complete(const Err(DatabaseFailure()));
    await first;

    unawaited(service.requestSync());
    expect(syncCount, 2);
    finishSync();
  });

  test('syncs on start, on change events and on resume; opens taps', () async {
    service.onInit();
    expect(syncCount, 1, reason: 'startup sync');
    finishSync();
    await pumpEventQueue();

    trigger.add(null);
    await pumpEventQueue();
    expect(syncCount, 2);
    finishSync();
    await pumpEventQueue();

    service.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(syncCount, 3);
    finishSync();
    await pumpEventQueue();

    service.didChangeAppLifecycleState(AppLifecycleState.paused);
    expect(syncCount, 3);

    const tap = NotificationTap(reminderId: 'r1', itemId: 'i1');
    taps.add(tap);
    await pumpEventQueue();
    expect(opened.single.reminderId, 'r1');

    service.onClose();
    trigger.add(null);
    await pumpEventQueue();
    expect(syncCount, 3, reason: 'no syncs after close');
  });
}
