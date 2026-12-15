import '../../../../core/database/tables.dart';
import '../../../../core/utils/calendar_date.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_input.dart';

/// Row ⇄ entity conversion for `reminders` (joined with the item).
abstract final class ReminderModel {
  /// SELECT list matching [fromMap]; reminders are aliased `r`, items `i`.
  static const columns =
      '''
    r.*, i.${Cols.name} AS item_name,
    i.${ItemCols.warrantyExpiresOn} AS item_warranty,
    i.${ItemCols.expiresOn} AS item_expires''';

  static const joins =
      'LEFT JOIN ${Tables.items} i ON i.${Cols.id} = r.${ReminderCols.itemId}';

  static Reminder fromMap(Map<String, Object?> map) {
    final kind = ReminderKind.values.byName(map[ReminderCols.kind]! as String);
    return Reminder(
      id: map[Cols.id]! as String,
      notificationId: map[ReminderCols.notificationId]! as int,
      kind: kind,
      itemId: map[ReminderCols.itemId] as String?,
      itemName: map['item_name'] as String?,
      title: map[ReminderCols.title] as String?,
      customDate: CalendarDate.fromDb(map[ReminderCols.remindOn]),
      leadDays: map[ReminderCols.leadDays]! as int,
      itemDate: switch (kind) {
        ReminderKind.warranty => CalendarDate.fromDb(map['item_warranty']),
        ReminderKind.expiry => CalendarDate.fromDb(map['item_expires']),
        ReminderKind.custom => null,
      },
      minuteOfDay: map[ReminderCols.minuteOfDay]! as int,
      isEnabled: map[ReminderCols.isEnabled] == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map[Cols.createdAt]! as int,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        map[Cols.updatedAt]! as int,
      ),
    );
  }

  /// Editable fields of a (normalized) input.
  static Map<String, Object?> editableFields(ReminderInput input) => {
    ReminderCols.title: input.title,
    ReminderCols.remindOn: CalendarDate.toDb(input.customDate),
    ReminderCols.leadDays: input.leadDays,
    ReminderCols.minuteOfDay: input.minuteOfDay,
    ReminderCols.isEnabled: input.isEnabled ? 1 : 0,
  };
}
