import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/clock.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../entities/reminder.dart';
import '../entities/reminder_input.dart';
import '../repositories/reminder_repository.dart';
import 'item_date_lookup.dart';
import 'reminder_rules.dart';

/// Validates and saves a new reminder. Scheduling happens in
/// `SyncReminders`, which runs after every reminder change.
class CreateReminder implements UseCase<Reminder, ReminderInput> {
  const CreateReminder(this._reminders, this._items, this._clock);

  final ReminderRepository _reminders;
  final ItemRepository _items;
  final Clock _clock;

  @override
  Future<Result<Reminder>> call(ReminderInput params) async {
    final input = params.normalized();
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
    return _reminders.createReminder(input);
  }
}
