import '../../../../core/error/result.dart';
import '../entities/reminder.dart';
import '../entities/scheduled_notification.dart';
import '../repositories/notification_scheduler.dart';
import '../repositories/reminder_repository.dart';

/// All reminders, or only those of one item.
class GetReminders {
  const GetReminders(this._repository);

  final ReminderRepository _repository;

  Future<Result<List<Reminder>>> call({String? itemId}) =>
      _repository.getReminders(itemId: itemId);
}

class GetReminder {
  const GetReminder(this._repository);

  final ReminderRepository _repository;

  Future<Result<Reminder>> call(String id) => _repository.getReminder(id);
}

/// Deleting a reminder; its notification is cancelled by the next sync.
class DeleteReminder {
  const DeleteReminder(this._repository);

  final ReminderRepository _repository;

  Future<Result<void>> call(String id) => _repository.deleteReminder(id);
}

class WatchReminderChanges {
  const WatchReminderChanges(this._repository);

  final ReminderRepository _repository;

  Stream<void> call() => _repository.changes;
}

class GetNotificationPermission {
  const GetNotificationPermission(this._scheduler);

  final NotificationScheduler _scheduler;

  Future<NotificationPermission> call() => _scheduler.permission();
}

/// Asks for notification permission only when it isn't granted yet.
class RequestNotificationPermission {
  const RequestNotificationPermission(this._scheduler);

  final NotificationScheduler _scheduler;

  Future<NotificationPermission> call() async {
    final current = await _scheduler.permission();
    if (current == NotificationPermission.granted) return current;
    return _scheduler.requestPermission();
  }
}
