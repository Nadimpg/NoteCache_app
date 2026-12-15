import '../../../../core/error/failures.dart';
import '../../../../core/utils/validators.dart';
import '../entities/reminder.dart';
import '../entities/reminder_input.dart';

/// Field keys for reminder validation messages.
abstract final class ReminderFields {
  static const title = 'title';
  static const date = 'date';
  static const item = 'item';
  static const leadDays = 'leadDays';
  static const time = 'time';
}

/// Lead times offered for warranty/expiry reminders (days before).
const List<int> reminderLeadDayOptions = [0, 1, 7, 30];

const int maxReminderLeadDays = 365;

/// A [Reminder] built from unsaved [input], for validation and previews.
/// [itemDate] is the item's warranty/expiry date for those kinds.
Reminder reminderPreview(
  ReminderInput input, {
  DateTime? itemDate,
  String? itemName,
}) {
  final epoch = DateTime.fromMillisecondsSinceEpoch(0);
  return Reminder(
    id: '',
    notificationId: 0,
    kind: input.kind,
    itemId: input.itemId,
    itemName: itemName,
    title: input.title,
    customDate: input.customDate,
    leadDays: input.leadDays,
    itemDate: itemDate,
    minuteOfDay: input.minuteOfDay,
    isEnabled: input.isEnabled,
    createdAt: epoch,
    updatedAt: epoch,
  );
}

/// Every broken rule of a (normalized) [input], by [ReminderFields] key.
///
/// [itemDate] is the item's warranty end / expiry date for those kinds;
/// [now] is local time.
Map<String, String> validateReminderInput(
  ReminderInput input, {
  required DateTime now,
  DateTime? itemDate,
}) {
  final errors = <String, String>{};
  switch (input.kind) {
    case ReminderKind.custom:
      if (Validators.requiredName(input.title, 'Enter a title')
          case final message?) {
        errors[ReminderFields.title] = message;
      }
      if (input.customDate == null) {
        errors[ReminderFields.date] = 'Choose a date';
      }
    case ReminderKind.warranty || ReminderKind.expiry:
      if (input.itemId == null) {
        errors[ReminderFields.item] = 'Choose an item';
      } else if (itemDate == null) {
        errors[ReminderFields.date] = input.kind == ReminderKind.warranty
            ? 'This item has no warranty date. Add one to the item first.'
            : 'This item has no expiry date. Add one to the item first.';
      }
      if (input.leadDays < 0 || input.leadDays > maxReminderLeadDays) {
        errors[ReminderFields.leadDays] =
            'Choose between 0 and $maxReminderLeadDays days';
      }
  }
  if (input.minuteOfDay < 0 || input.minuteOfDay > 24 * 60 - 1) {
    errors[ReminderFields.time] = 'Choose a valid time';
  }

  if (errors.isEmpty && input.isEnabled) {
    final fireAt = reminderPreview(input, itemDate: itemDate).fireAt;
    if (fireAt != null && !fireAt.isAfter(now)) {
      errors[ReminderFields.date] = input.kind == ReminderKind.custom
          ? 'Choose a time in the future'
          : 'That day has already passed. Choose a shorter lead time.';
    }
  }
  return errors;
}

/// The first validation problem as a failure, or `null`.
ValidationFailure? firstReminderFailure(
  ReminderInput input, {
  required DateTime now,
  DateTime? itemDate,
}) {
  final errors = validateReminderInput(input, now: now, itemDate: itemDate);
  if (errors.isEmpty) return null;
  final MapEntry(:key, :value) = errors.entries.first;
  return ValidationFailure(key, value);
}
