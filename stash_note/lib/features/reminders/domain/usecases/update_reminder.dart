import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/clock.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../entities/reminder.dart';
import '../entities/reminder_input.dart';
import '../repositories/reminder_repository.dart';
import 'item_date_lookup.dart';
import 'reminder_rules.dart';

class UpdateReminderParams {
  const UpdateReminderParams(this.id, this.input);

  final String id;
  final ReminderInput input;
}

/// Validates and saves changes. A reminder's kind and item never change;
/// those values are taken from the saved reminder.
class UpdateReminder implements UseCase<Reminder, UpdateReminderParams> {
  const UpdateReminder(this._reminders, this._items, this._clock);

  final ReminderRepository _reminders;
  final ItemRepository _items;
  final Clock _clock;

  @override
  Future<Result<Reminder>> call(UpdateReminderParams params) async {
    final Reminder existing;
    switch (await _reminders.getReminder(params.id)) {
      case Success(:final value):
        existing = value;
      case Err(:final failure):
        return Err(failure);
    }
    final input = ReminderInput(
      kind: existing.kind,
      itemId: existing.itemId,
      title: params.input.title,
      customDate: params.input.customDate,
      leadDays: params.input.leadDays,
      minuteOfDay: params.input.minuteOfDay,
      isEnabled: params.input.isEnabled,
    ).normalized();

    final DateTime? itemDate;
    switch (await lookUpItemDate(_items, input.kind, input.itemId)) {
      case Success(:final value):
        itemDate = value;
      case Err(:final failure):
        return Err(failure);
    }
    final failure = firstReminderFailure(
      input,
      now: _clock.now(),
      itemDate: itemDate,
    );
    if (failure != null) return Err(failure);
    return _reminders.updateReminder(params.id, input);
  }
}
