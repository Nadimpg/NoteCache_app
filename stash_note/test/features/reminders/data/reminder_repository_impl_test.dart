import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/core/database/app_database.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stash_note/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder_input.dart';
import 'package:stash_note/features/reminders/domain/usecases/sync_reminders.dart';

import '../../../helpers/reminder_fakes.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late FakeClock clock;
  late ReminderRepositoryImpl repository;

  setUp(() async {
    clock = FakeClock(DateTime(2026, 3, 1, 12));
    final ids = SequentialIds();
    database = await openTestDatabase(clock: clock, ids: ids);
    repository = ReminderRepositoryImpl(
      ReminderLocalDataSource(database, ids, clock),
      const LoggerService(),
    );
    await database.db.insert('items', {
      'id': 'drill',
      'name': 'Drill',
      'warranty_expires_on': '2026-06-01',
      'expires_on': null,
      'created_at': 1,
      'updated_at': 1,
    });
  });
  tearDown(() => database.close());

  T value<T>(Result<T> result) => switch (result) {
    Success(:final value) => value,
    Err(:final failure) => throw StateError(failure.message),
  };

  final custom = ReminderInput(
    kind: ReminderKind.custom,
    title: 'Renew passport',
    customDate: DateTime(2026, 3, 10),
    minuteOfDay: 8 * 60 + 15,
  );
  const warranty = ReminderInput(
    kind: ReminderKind.warranty,
    itemId: 'drill',
    leadDays: 7,
  );

  test('creates and reads back a custom reminder', () async {
    final created = value(await repository.createReminder(custom));

    expect(created.kind, ReminderKind.custom);
    expect(created.title, 'Renew passport');
    expect(created.customDate, DateTime(2026, 3, 10));
    expect(created.minuteOfDay, 8 * 60 + 15);
    expect(created.isEnabled, isTrue);
    expect(created.createdAt, clock.now());
    expect(value(await repository.getReminder(created.id)), created);
  });

  test('warranty reminder joins the item name and date', () async {
    final r = value(await repository.createReminder(warranty));
    expect(r.itemName, 'Drill');
    expect(r.itemDate, DateTime(2026, 6, 1));
    expect(r.remindOn, DateTime(2026, 5, 25));
  });

  test('editing the item date moves the reminder', () async {
    final r = value(await repository.createReminder(warranty));
    await database.db.update('items', {
      'warranty_expires_on': '2026-07-01',
    }, where: "id = 'drill'");
    final reread = value(await repository.getReminder(r.id));
    expect(reread.remindOn, DateTime(2026, 6, 24));

    await database.db.update('items', {
      'warranty_expires_on': null,
    }, where: "id = 'drill'");
    expect(
      value(await repository.getReminder(r.id)).statusAt(clock.now()),
      ReminderStatus.missingDate,
    );
  });

  test('notification ids are unique and increasing, never reused', () async {
    final a = value(await repository.createReminder(custom));
    final b = value(await repository.createReminder(custom));
    expect(b.notificationId, greaterThan(a.notificationId));

    final c = value(await repository.createReminder(warranty));
    expect({
      a.notificationId,
      b.notificationId,
      c.notificationId,
    }, hasLength(3));
  });

  test('only one warranty reminder per item', () async {
    value(await repository.createReminder(warranty));
    final second = await repository.createReminder(warranty);
    expect(
      second,
      isA<Err<Reminder>>().having(
        (e) => e.failure,
        'failure',
        isA<ConflictFailure>().having(
          (f) => f.message,
          'message',
          contains('already has a warranty reminder'),
        ),
      ),
    );
    // Several custom reminders for one item are fine.
    final itemCustom = ReminderInput(
      kind: ReminderKind.custom,
      itemId: 'drill',
      title: 'Oil it',
      customDate: DateTime(2026, 4, 1),
    );
    value(await repository.createReminder(itemCustom));
    value(await repository.createReminder(itemCustom));
    expect(value(await repository.getReminders(itemId: 'drill')), hasLength(3));
  });

  test('updates editable fields and timestamp', () async {
    final r = value(await repository.createReminder(warranty));
    clock.advance(const Duration(hours: 1));
    final updated = value(
      await repository.updateReminder(
        r.id,
        const ReminderInput(
          kind: ReminderKind.warranty,
          itemId: 'drill',
          leadDays: 30,
          minuteOfDay: 600,
          isEnabled: false,
        ),
      ),
    );
    expect(updated.leadDays, 30);
    expect(updated.minuteOfDay, 600);
    expect(updated.isEnabled, isFalse);
    expect(updated.updatedAt, clock.now());
    expect(updated.notificationId, r.notificationId);
  });

  test('enable/disable and delete', () async {
    final r = value(await repository.createReminder(custom));
    value(await repository.setEnabled(r.id, isEnabled: false));
    expect(value(await repository.getReminder(r.id)).isEnabled, isFalse);

    value(await repository.deleteReminder(r.id));
    expect(
      await repository.getReminder(r.id),
      isA<Err<Reminder>>().having(
        (e) => e.failure.message,
        'message',
        'This reminder no longer exists.',
      ),
    );
    expect(
      await repository.deleteReminder(r.id),
      isA<Err<void>>().having((e) => e.failure, 'f', isA<NotFoundFailure>()),
    );
  });

  test('deleting the item deletes its reminders', () async {
    value(await repository.createReminder(warranty));
    value(await repository.createReminder(custom));
    await database.db.delete('items', where: "id = 'drill'");
    final left = value(await repository.getReminders());
    expect(left.map((r) => r.kind), [ReminderKind.custom]);
  });

  test('every write emits a change', () async {
    final events = <void>[];
    final sub = repository.changes.listen(events.add);
    final r = value(await repository.createReminder(custom));
    await repository.updateReminder(r.id, custom);
    await repository.setEnabled(r.id, isEnabled: false);
    await repository.deleteReminder(r.id);
    await repository.deleteReminder(r.id); // fails: no event
    await Future<void>.delayed(Duration.zero);
    expect(events, hasLength(4));
    await sub.cancel();
  });

  group('end to end with sync', () {
    late FakeNotificationScheduler scheduler;
    late SyncReminders sync;

    setUp(() {
      scheduler = FakeNotificationScheduler();
      sync = SyncReminders(
        repository,
        scheduler,
        clock,
        formatDate: (d) => '$d',
        toInstant: (local) => DateTime.utc(
          local.year,
          local.month,
          local.day,
          local.hour,
          local.minute,
        ),
      );
    });

    test('schedule, reschedule on item edit, cancel on delete', () async {
      final r = value(await repository.createReminder(warranty));
      await sync();
      expect(
        scheduler.scheduledById[r.notificationId]!.fireAt,
        DateTime.utc(2026, 5, 25, 9),
      );

      await database.db.update('items', {
        'warranty_expires_on': '2026-08-01',
      }, where: "id = 'drill'");
      await sync();
      expect(scheduler.scheduledById, hasLength(1));
      expect(
        scheduler.scheduledById[r.notificationId]!.fireAt,
        DateTime.utc(2026, 7, 25, 9),
      );

      await database.db.delete('items', where: "id = 'drill'");
      await sync();
      expect(scheduler.scheduledById, isEmpty);
    });
  });
}
