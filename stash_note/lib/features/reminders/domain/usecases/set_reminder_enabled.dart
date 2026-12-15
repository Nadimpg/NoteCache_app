import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/clock.dart';
import '../entities/reminder.dart';
import '../repositories/reminder_repository.dart';
import 'reminder_rules.dart';

class SetReminderEnabledParams {
  const SetReminderEnabledParams(this.id, {required this.isEnabled});

  final String id;
  final bool isEnabled;
}

/// Turns a reminder on or off. Turning on a reminder that can't fire
/// (time passed, item date removed) is refused with a helpful message.
class SetReminderEnabled implements UseCase<void, SetReminderEnabledParams> {
  const SetReminderEnabled(this._reminders, this._clock);

  final ReminderRepository _reminders;
  final Clock _clock;

  @override
  Future<Result<void>> call(SetReminderEnabledParams params) async {
    if (params.isEnabled) {
      final Reminder reminder;
      switch (await _reminders.getReminder(params.id)) {
        case Success(:final value):
          reminder = value;
        case Err(:final failure):
          return Err(failure);
      }
      final enabled = Reminder(
        id: reminder.id,
        notificationId: reminder.notificationId,
        kind: reminder.kind,
        itemId: reminder.itemId,
        title: reminder.title,
        customDate: reminder.customDate,
        leadDays: reminder.leadDays,
        itemDate: reminder.itemDate,
        minuteOfDay: reminder.minuteOfDay,
        isEnabled: true,
        createdAt: reminder.createdAt,
        updatedAt: reminder.updatedAt,
      );
      switch (enabled.statusAt(_clock.now())) {
        case ReminderStatus.missingDate:
          return Err(
            ValidationFailure(
              ReminderFields.date,
              enabled.kind == ReminderKind.warranty
                  ? 'Add a warranty date to the item first.'
                  : 'Add an expiry date to the item first.',
            ),
          );
        case ReminderStatus.past:
          return const Err(
            ValidationFailure(
              ReminderFields.date,
              'This reminder’s time has passed. Edit it to choose a new date.',
            ),
          );
        case ReminderStatus.upcoming || ReminderStatus.disabled:
          break;
      }
    }
    return _reminders.setEnabled(params.id, isEnabled: params.isEnabled);
  }
}
