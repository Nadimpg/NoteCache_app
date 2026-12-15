import '../entities/reminder.dart';

/// Notification texts. Date formatting is injected (locale-aware in the
/// app, fixed in tests).
class ReminderMessages {
  const ReminderMessages(this._formatDate);

  final String Function(DateTime date) _formatDate;

  String title(Reminder r) => switch (r.kind) {
    ReminderKind.warranty => 'Warranty ending: ${r.itemName ?? 'an item'}',
    ReminderKind.expiry => 'Expiring: ${r.itemName ?? 'an item'}',
    ReminderKind.custom => r.title ?? 'Reminder',
  };

  String body(Reminder r) {
    final date = r.itemDate;
    return switch (r.kind) {
      ReminderKind.warranty when r.leadDays == 0 || date == null =>
        'The warranty ends today.',
      ReminderKind.warranty => 'The warranty ends on ${_formatDate(date!)}.',
      ReminderKind.expiry when r.leadDays == 0 || date == null =>
        'It expires today.',
      ReminderKind.expiry => 'It expires on ${_formatDate(date!)}.',
      ReminderKind.custom => switch (r.itemName) {
        final name? => 'About: $name',
        null => 'Your StashNote reminder.',
      },
    };
  }
}
