import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder.dart';
import 'package:stash_note/features/reminders/domain/usecases/group_reminders.dart';

import '../../../../helpers/reminder_fakes.dart';

void main() {
  test('groups by date, ignoring on/off; soonest / latest first', () {
    final now = DateTime(2026, 3, 10, 12);
    final groups = groupReminders([
      testReminder(id: 'later', customDate: DateTime(2026, 4, 1)),
      testReminder(id: 'soon', customDate: DateTime(2026, 3, 11)),
      testReminder(id: 'old', customDate: DateTime(2026, 1, 1)),
      testReminder(id: 'recent', customDate: DateTime(2026, 3, 1)),
      testReminder(
        id: 'off',
        customDate: DateTime(2026, 3, 20),
        isEnabled: false,
      ),
      testReminder(
        id: 'pastoff',
        customDate: DateTime(2026, 2, 1),
        isEnabled: false,
      ),
      testReminder(id: 'nodate', kind: ReminderKind.expiry, itemId: 'i'),
    ], now);

    expect(groups.upcoming.map((r) => r.id), ['soon', 'off', 'later']);
    expect(groups.past.map((r) => r.id), ['recent', 'pastoff', 'old']);
    expect(groups.needsDate.map((r) => r.id), ['nodate']);
    expect(groups.isEmpty, isFalse);
    expect(groupReminders(const [], now).isEmpty, isTrue);
  });
}
