import '../../../../core/utils/calendar_date.dart';
import 'reminder.dart';

/// Values for creating or editing a reminder.
class ReminderInput {
  const ReminderInput({
    required this.kind,
    this.itemId,
    this.title,
    this.customDate,
    this.leadDays = 0,
    this.minuteOfDay = defaultMinuteOfDay,
    this.isEnabled = true,
  });

  /// 09:00.
  static const int defaultMinuteOfDay = 9 * 60;

  final ReminderKind kind;
  final String? itemId;
  final String? title;
  final DateTime? customDate;
  final int leadDays;
  final int minuteOfDay;
  final bool isEnabled;

  /// Trimmed title (blank → null); date without time; fields that don't
  /// apply to [kind] cleared.
  ReminderInput normalized() {
    final text = title?.trim();
    final custom = kind == ReminderKind.custom;
    return ReminderInput(
      kind: kind,
      itemId: itemId,
      title: custom && text != null && text.isNotEmpty ? text : null,
      customDate: custom && customDate != null
          ? CalendarDate.dateOnly(customDate!)
          : null,
      leadDays: custom ? 0 : leadDays,
      minuteOfDay: minuteOfDay,
      isEnabled: isEnabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderInput &&
      other.kind == kind &&
      other.itemId == itemId &&
      other.title == title &&
      other.customDate == customDate &&
      other.leadDays == leadDays &&
      other.minuteOfDay == minuteOfDay &&
      other.isEnabled == isEnabled;

  @override
  int get hashCode => Object.hash(
    kind,
    itemId,
    title,
    customDate,
    leadDays,
    minuteOfDay,
    isEnabled,
  );
}
