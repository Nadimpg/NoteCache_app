import '../../../../core/utils/calendar_date.dart';

/// What a reminder is about.
enum ReminderKind {
  /// Before an item's warranty ends; follows the item's warranty date.
  warranty,

  /// Before an item expires; follows the item's expiry date.
  expiry,

  /// A date and title the user picks.
  custom;

  /// Warranty and expiry reminders derive their date from the item.
  bool get followsItemDate => this != custom;
}

/// Where a reminder stands at a given moment.
enum ReminderStatus {
  /// Enabled and due in the future: a notification is scheduled.
  upcoming,

  /// The reminder time has passed.
  past,

  /// Turned off by the user.
  disabled,

  /// A warranty/expiry reminder whose item no longer has that date.
  missingDate,
}

/// A local reminder.
///
/// Dates are calendar dates; [minuteOfDay] is local wall-clock time. The
/// exact instant is computed only when scheduling ([fireAt]), so reminders
/// stay at "9:00 on the 13th" even if the time zone changes.
class Reminder {
  const Reminder({
    required this.id,
    required this.notificationId,
    required this.kind,
    required this.minuteOfDay,
    required this.isEnabled,
    required this.createdAt,
    required this.updatedAt,
    this.itemId,
    this.itemName,
    this.title,
    this.customDate,
    this.leadDays = 0,
    this.itemDate,
  });

  final String id;

  /// Stable id of the system notification for this reminder.
  final int notificationId;
  final ReminderKind kind;
  final String? itemId;
  final String? itemName;

  /// Custom reminders only.
  final String? title;

  /// Custom reminders only: the day to remind on.
  final DateTime? customDate;

  /// Warranty/expiry reminders: days before [itemDate].
  final int leadDays;

  /// Warranty/expiry reminders: the item's warranty end or expiry date
  /// (`null` if the item has none).
  final DateTime? itemDate;

  /// Minutes after local midnight (540 = 09:00).
  final int minuteOfDay;
  final bool isEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The calendar day the reminder is due, or `null` if unknown.
  DateTime? get remindOn => kind.followsItemDate
      ? switch (itemDate) {
          final date? => CalendarDate.addDays(date, -leadDays),
          null => null,
        }
      : customDate;

  /// Local wall-clock date and time the reminder is due.
  DateTime? get fireAt => switch (remindOn) {
    final day? => DateTime(
      day.year,
      day.month,
      day.day,
      minuteOfDay ~/ 60,
      minuteOfDay % 60,
    ),
    null => null,
  };

  ReminderStatus statusAt(DateTime now) {
    if (!isEnabled) return ReminderStatus.disabled;
    final at = fireAt;
    if (at == null) return ReminderStatus.missingDate;
    return at.isAfter(now) ? ReminderStatus.upcoming : ReminderStatus.past;
  }

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.notificationId == notificationId &&
      other.kind == kind &&
      other.itemId == itemId &&
      other.itemName == itemName &&
      other.title == title &&
      other.customDate == customDate &&
      other.leadDays == leadDays &&
      other.itemDate == itemDate &&
      other.minuteOfDay == minuteOfDay &&
      other.isEnabled == isEnabled &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    notificationId,
    kind,
    itemId,
    itemName,
    title,
    customDate,
    leadDays,
    itemDate,
    minuteOfDay,
    isEnabled,
    createdAt,
    updatedAt,
  );
}
