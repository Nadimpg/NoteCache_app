import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder_input.dart';

import '../../../../helpers/reminder_fakes.dart';

void main() {
  group('remindOn / fireAt', () {
    test('custom reminder fires on its date at its local time', () {
      final r = testReminder(
        customDate: DateTime(2026, 3, 10),
        minuteOfDay: 18 * 60 + 30,
      );
      expect(r.remindOn, DateTime(2026, 3, 10));
      expect(r.fireAt, DateTime(2026, 3, 10, 18, 30));
    });

    test('warranty reminder is lead days before the item date', () {
      final r = testReminder(
        kind: ReminderKind.warranty,
        itemId: 'i',
        itemDate: DateTime(2026, 3, 1),
        leadDays: 7,
      );
      expect(r.remindOn, DateTime(2026, 2, 22));
      expect(r.fireAt, DateTime(2026, 2, 22, 9));
    });

    test('lead days cross month and year boundaries', () {
      final r = testReminder(
        kind: ReminderKind.expiry,
        itemId: 'i',
        itemDate: DateTime(2027, 1, 5),
        leadDays: 30,
      );
      expect(r.remindOn, DateTime(2026, 12, 6));
    });

    test('calendar arithmetic is not shifted by DST transitions', () {
      // 30 days before a date after a DST change is still midnight-based.
      final r = testReminder(
        kind: ReminderKind.warranty,
        itemId: 'i',
        itemDate: DateTime(2026, 4, 15),
        leadDays: 30,
      );
      expect(r.remindOn, DateTime(2026, 3, 16));
      expect(r.fireAt!.hour, 9);
    });

    test('item without the date has no fire time', () {
      final r = testReminder(kind: ReminderKind.warranty, itemId: 'i');
      expect(r.remindOn, isNull);
      expect(r.fireAt, isNull);
    });
  });

  group('statusAt', () {
    final now = DateTime(2026, 3, 10, 8);

    test('upcoming when enabled and in the future', () {
      expect(testReminder().statusAt(now), ReminderStatus.upcoming);
    });

    test('past once the time is reached', () {
      expect(
        testReminder().statusAt(DateTime(2026, 3, 10, 9)),
        ReminderStatus.past,
      );
    });

    test('disabled wins over everything', () {
      expect(
        testReminder(isEnabled: false).statusAt(now),
        ReminderStatus.disabled,
      );
    });

    test('missing date for derived reminders without item date', () {
      expect(
        testReminder(kind: ReminderKind.expiry, itemId: 'i').statusAt(now),
        ReminderStatus.missingDate,
      );
    });
  });

  test('ReminderInput.normalized trims and clears fields of other kinds', () {
    final custom = ReminderInput(
      kind: ReminderKind.custom,
      title: '  Call plumber ',
      customDate: DateTime(2026, 3, 10, 15, 45),
      leadDays: 7,
    ).normalized();
    expect(custom.title, 'Call plumber');
    expect(custom.customDate, DateTime(2026, 3, 10));
    expect(custom.leadDays, 0);

    final warranty = ReminderInput(
      kind: ReminderKind.warranty,
      itemId: 'i',
      title: 'ignored',
      customDate: DateTime(2026),
      leadDays: 7,
    ).normalized();
    expect(warranty.title, isNull);
    expect(warranty.customDate, isNull);
    expect(warranty.leadDays, 7);

    expect(
      const ReminderInput(
        kind: ReminderKind.custom,
        title: '   ',
      ).normalized().title,
      isNull,
    );
  });
}
