import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder.dart';
import 'package:stash_note/features/reminders/domain/entities/scheduled_notification.dart';
import 'package:stash_note/features/reminders/domain/usecases/sync_reminders.dart';

import '../../../../helpers/reminder_fakes.dart';
import '../../../../helpers/test_database.dart';

void main() {
  late MockReminderRepository repository;
  late FakeNotificationScheduler scheduler;
  late FakeClock clock;
  late List<Reminder> saved;
  late Duration utcOffset;
  late SyncReminders sync;

  setUp(() {
    repository = MockReminderRepository();
    scheduler = FakeNotificationScheduler();
    clock = FakeClock(DateTime(2026, 3, 1, 12));
    saved = [];
    // Simulated device time zone: local wall time = UTC + offset.
    utcOffset = const Duration(hours: 6);
    when(() => repository.getReminders(itemId: any(named: 'itemId')))
        .thenAnswer((_) async => Success(List.of(saved)));
    sync = SyncReminders(
      repository,
      scheduler,
      clock,
      formatDate: (d) => '${d.year}-${d.month}-${d.day}',
      toInstant: (local) => DateTime.utc(
        local.year,
        local.month,
        local.day,
        local.hour,
        local.minute,
      ).subtract(utcOffset),
    );
  });

  Future<SyncResult> run() async => switch (await sync()) {
    Success(:final value) => value,
    Err(:final failure) => throw StateError(failure.message),
  };

  group('scheduling', () {
    test('schedules one notification per upcoming reminder', () async {
      saved = [
        testReminder(customDate: DateTime(2026, 3, 10)),
        testReminder(
          id: 'r2',
          notificationId: 2,
          kind: ReminderKind.warranty,
          itemId: 'i1',
          itemName: 'Drill',
          itemDate: DateTime(2026, 4, 1),
          leadDays: 7,
        ),
      ];

      final result = await run();

      expect(result.scheduled, 2);
      expect(scheduler.scheduledById.keys, unorderedEquals([1, 2]));
      final custom = scheduler.scheduledById[1]!;
      expect(custom.title, 'Renew passport');
      expect(custom.reminderId, 'r1');
      // 09:00 local at UTC+6 = 03:00 UTC.
      expect(custom.fireAt, DateTime.utc(2026, 3, 10, 3));
      final warranty = scheduler.scheduledById[2]!;
      expect(warranty.title, 'Warranty ending: Drill');
      expect(warranty.body, 'The warranty ends on 2026-4-1.');
      expect(warranty.itemId, 'i1');
      expect(warranty.fireAt, DateTime.utc(2026, 3, 25, 3));
    });

    test('skips disabled, past and date-less reminders', () async {
      saved = [
        testReminder(isEnabled: false),
        testReminder(
          id: 'r2',
          notificationId: 2,
          customDate: DateTime(2026, 2, 1),
        ),
        testReminder(
          id: 'r3',
          notificationId: 3,
          kind: ReminderKind.expiry,
          itemId: 'i',
        ),
      ];

      final result = await run();

      expect(result.scheduled, 0);
      expect(scheduler.scheduleCalls, isEmpty);
    });
  });

  group('no duplicates', () {
    test('a second sync with nothing changed schedules nothing', () async {
      saved = [testReminder(customDate: DateTime(2026, 3, 10))];
      await run();
      scheduler.resetCalls();

      final result = await run();

      expect(result.unchanged, 1);
      expect(result.scheduled, 0);
      expect(scheduler.scheduleCalls, isEmpty);
      expect(scheduler.cancelCalls, isEmpty);
      expect(scheduler.scheduledById, hasLength(1));
    });

    test('rescheduling replaces by the same id', () async {
      saved = [testReminder(customDate: DateTime(2026, 3, 10))];
      await run();
      saved = [testReminder(customDate: DateTime(2026, 3, 12))];

      await run();

      expect(scheduler.scheduledById, hasLength(1));
      expect(scheduler.scheduledById[1]!.fireAt, DateTime.utc(2026, 3, 12, 3));
    });

    test('if pending cannot be read, it still schedules by id and '
        'cancels nothing', () async {
      scheduler.pendingUnavailable = true;
      saved = [testReminder(customDate: DateTime(2026, 3, 10))];

      final result = await run();

      expect(result.scheduled, 1);
      expect(result.cancelled, 0);
      expect(scheduler.cancelCalls, isEmpty);
    });
  });

  group('rescheduling', () {
    setUp(() async {
      saved = [
        testReminder(customDate: DateTime(2026, 3, 10)),
        testReminder(
          id: 'r2',
          notificationId: 2,
          kind: ReminderKind.expiry,
          itemId: 'i1',
          itemName: 'Milk',
          itemDate: DateTime(2026, 3, 20),
          leadDays: 1,
        ),
      ];
      await run();
      scheduler.resetCalls();
    });

    test('when the custom date changes', () async {
      saved[0] = testReminder(customDate: DateTime(2026, 3, 15));
      final result = await run();
      expect(result.scheduled, 1);
      expect(result.unchanged, 1);
      expect(scheduler.scheduleCalls.single.id, 1);
      expect(scheduler.scheduledById[1]!.fireAt, DateTime.utc(2026, 3, 15, 3));
    });

    test('when the time of day changes', () async {
      saved[0] = testReminder(
        customDate: DateTime(2026, 3, 10),
        minuteOfDay: 20 * 60,
      );
      await run();
      expect(scheduler.scheduledById[1]!.fireAt, DateTime.utc(2026, 3, 10, 14));
    });

    test('when the item date changes', () async {
      saved[1] = testReminder(
        id: 'r2',
        notificationId: 2,
        kind: ReminderKind.expiry,
        itemId: 'i1',
        itemName: 'Milk',
        itemDate: DateTime(2026, 3, 25),
        leadDays: 1,
      );
      await run();
      expect(scheduler.scheduleCalls.single.id, 2);
      expect(scheduler.scheduledById[2]!.fireAt, DateTime.utc(2026, 3, 24, 3));
      expect(scheduler.scheduledById[2]!.body, 'It expires on 2026-3-25.');
    });

    test('when the lead time changes', () async {
      saved[1] = testReminder(
        id: 'r2',
        notificationId: 2,
        kind: ReminderKind.expiry,
        itemId: 'i1',
        itemName: 'Milk',
        itemDate: DateTime(2026, 3, 20),
        leadDays: 7,
      );
      await run();
      expect(scheduler.scheduledById[2]!.fireAt, DateTime.utc(2026, 3, 13, 3));
    });

    test('when the item is renamed (notification text)', () async {
      saved[1] = testReminder(
        id: 'r2',
        notificationId: 2,
        kind: ReminderKind.expiry,
        itemId: 'i1',
        itemName: 'Oat milk',
        itemDate: DateTime(2026, 3, 20),
        leadDays: 1,
      );
      await run();
      expect(scheduler.scheduledById[2]!.title, 'Expiring: Oat milk');
    });

    test('after a time zone change, at the same local wall time', () async {
      utcOffset = const Duration(hours: -5); // flew to New York
      final result = await run();
      expect(result.scheduled, 2);
      // Still 09:00 local, now UTC-5 = 14:00 UTC.
      expect(scheduler.scheduledById[1]!.fireAt, DateTime.utc(2026, 3, 10, 14));
      expect(scheduler.scheduledById, hasLength(2));
    });
  });

  group('cancellation', () {
    setUp(() async {
      saved = [
        testReminder(customDate: DateTime(2026, 3, 10)),
        testReminder(
          id: 'r2',
          notificationId: 2,
          kind: ReminderKind.warranty,
          itemId: 'i1',
          itemDate: DateTime(2026, 6, 1),
        ),
      ];
      await run();
      scheduler.resetCalls();
    });

    test('when a reminder is turned off', () async {
      saved[0] = testReminder(
        customDate: DateTime(2026, 3, 10),
        isEnabled: false,
      );
      final result = await run();
      expect(result.cancelled, 1);
      expect(scheduler.cancelCalls, [1]);
      expect(scheduler.scheduledById.keys, [2]);
    });

    test('when a reminder is deleted', () async {
      saved.removeAt(0);
      await run();
      expect(scheduler.cancelCalls, [1]);
    });

    test('when the item and its reminders are deleted', () async {
      saved.removeAt(1);
      await run();
      expect(scheduler.cancelCalls, [2]);
    });

    test('when the item date is removed', () async {
      saved[1] = testReminder(
        id: 'r2',
        notificationId: 2,
        kind: ReminderKind.warranty,
        itemId: 'i1',
      );
      await run();
      expect(scheduler.cancelCalls, [2]);
    });

    test('when the time has passed (e.g. clock moved forward)', () async {
      clock.current = DateTime(2026, 3, 10, 10);
      await run();
      expect(scheduler.cancelCalls, [1]);
      expect(scheduler.scheduledById.keys, [2]);
    });

    test('of stray notifications that belong to no reminder', () async {
      scheduler.scheduledById[99] = ScheduledNotification(
        id: 99,
        title: 'old',
        body: '',
        fireAt: DateTime.utc(2026, 5),
        reminderId: 'gone',
      );
      final result = await run();
      expect(scheduler.cancelCalls, [99]);
      expect(result.unchanged, 2);
    });

    test('turning back on schedules it again', () async {
      saved[0] = testReminder(
        customDate: DateTime(2026, 3, 10),
        isEnabled: false,
      );
      await run();
      saved[0] = testReminder(customDate: DateTime(2026, 3, 10));
      final result = await run();
      expect(result.scheduled, 1);
      expect(scheduler.scheduledById.keys, unorderedEquals([1, 2]));
    });
  });

  test('a failed schedule is counted and retried next sync', () async {
    saved = [testReminder(customDate: DateTime(2026, 3, 10))];
    scheduler.failingIds.add(1);
    expect((await run()).failed, 1);

    scheduler.failingIds.clear();
    expect((await run()).scheduled, 1);
  });

  test('a repository failure is returned and nothing is touched', () async {
    when(() => repository.getReminders(itemId: any(named: 'itemId')))
        .thenAnswer((_) async => const Err(DatabaseFailure()));
    scheduler.scheduledById[1] = ScheduledNotification(
      id: 1,
      title: 't',
      body: 'b',
      fireAt: DateTime.utc(2026, 5),
      reminderId: 'r1',
    );

    final result = await sync();

    expect(result, isA<Err<SyncResult>>());
    expect(scheduler.cancelCalls, isEmpty);
    expect(scheduler.scheduledById, hasLength(1));
  });
}
