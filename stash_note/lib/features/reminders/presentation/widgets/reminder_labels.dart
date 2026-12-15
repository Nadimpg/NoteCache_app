import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/reminder.dart';

/// Display texts and icons for reminders.
abstract final class ReminderLabels {
  static IconData icon(ReminderKind kind) => switch (kind) {
    ReminderKind.warranty => Icons.verified_user_outlined,
    ReminderKind.expiry => Icons.hourglass_bottom_rounded,
    ReminderKind.custom => Icons.notifications_none_rounded,
  };

  static String kind(ReminderKind kind) => switch (kind) {
    ReminderKind.warranty => 'Warranty',
    ReminderKind.expiry => 'Expiry',
    ReminderKind.custom => 'Custom',
  };

  static String title(Reminder r) => switch (r.kind) {
    ReminderKind.warranty => 'Warranty · ${r.itemName ?? 'Item'}',
    ReminderKind.expiry => 'Expiry · ${r.itemName ?? 'Item'}',
    ReminderKind.custom => r.title ?? 'Reminder',
  };

  static String lead(int days) => switch (days) {
    0 => 'On the day',
    1 => '1 day before',
    7 => '1 week before',
    30 => '1 month before',
    _ => '$days days before',
  };

  static String time(BuildContext context, int minuteOfDay) => TimeOfDay(
    hour: minuteOfDay ~/ 60,
    minute: minuteOfDay % 60,
  ).format(context);

  /// e.g. "Dec 15, 2026".
  static String date(DateTime date) => DateFormat.yMMMd().format(date);

  /// e.g. "Tue, Dec 15, 2026 · 9:00 AM".
  static String when(BuildContext context, DateTime at) =>
      '${DateFormat.yMMMEd().format(at)} · '
      '${time(context, at.hour * 60 + at.minute)}';
}
