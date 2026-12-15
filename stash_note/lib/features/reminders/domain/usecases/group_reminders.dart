import '../entities/reminder.dart';

/// Reminders split by date for the reminders screen.
///
/// Grouping ignores on/off, so switching a reminder never moves its row
/// (rows jumping under the finger cause mis-taps).
class ReminderGroups {
  const ReminderGroups({
    required this.now,
    this.upcoming = const [],
    this.needsDate = const [],
    this.past = const [],
  });

  /// The moment the groups were computed.
  final DateTime now;

  /// Due in the future, on or off; soonest first.
  final List<Reminder> upcoming;

  /// Warranty/expiry reminders whose item has no such date.
  final List<Reminder> needsDate;

  /// Due time passed; most recent first.
  final List<Reminder> past;

  bool get isEmpty => upcoming.isEmpty && needsDate.isEmpty && past.isEmpty;
}

ReminderGroups groupReminders(List<Reminder> reminders, DateTime now) {
  final upcoming = <Reminder>[];
  final needsDate = <Reminder>[];
  final past = <Reminder>[];
  for (final r in reminders) {
    switch (r.fireAt) {
      case null:
        needsDate.add(r);
      case final at when at.isAfter(now):
        upcoming.add(r);
      case _:
        past.add(r);
    }
  }
  // Both lists only hold reminders with a date.
  upcoming.sort((a, b) => a.fireAt!.compareTo(b.fireAt!));
  past.sort((a, b) => b.fireAt!.compareTo(a.fireAt!));
  return ReminderGroups(
    now: now,
    upcoming: upcoming,
    needsDate: needsDate,
    past: past,
  );
}
