import '../../../../core/error/result.dart';
import '../../../../core/utils/clock.dart';
import '../entities/reminder.dart';
import '../entities/scheduled_notification.dart';
import '../repositories/notification_scheduler.dart';
import '../repositories/reminder_repository.dart';
import 'reminder_messages.dart';

/// What a sync changed.
class SyncResult {
  const SyncResult({
    this.scheduled = 0,
    this.cancelled = 0,
    this.unchanged = 0,
    this.failed = 0,
  });

  final int scheduled;
  final int cancelled;
  final int unchanged;
  final int failed;

  @override
  String toString() =>
      'SyncResult(scheduled: $scheduled, cancelled: $cancelled, '
      'unchanged: $unchanged, failed: $failed)';
}

/// Makes the device's scheduled notifications match the saved reminders.
///
/// * Every upcoming, enabled reminder gets exactly one notification, keyed
///   by its stable `notificationId` — scheduling again replaces it, so
///   there are never duplicates.
/// * Notifications whose reminder was deleted, disabled, has passed or
///   lost its date are cancelled.
/// * Unchanged notifications are left alone.
/// * Fire instants are computed from the local date and time *now*, so a
///   sync after a time zone or clock change moves notifications to the
///   right moment.
class SyncReminders {
  SyncReminders(
    this._reminders,
    this._scheduler,
    this._clock, {
    required String Function(DateTime date) formatDate,
    DateTime Function(DateTime localWallTime)? toInstant,
  }) : _messages = ReminderMessages(formatDate),
       _toInstant = toInstant ?? ((local) => local.toUtc());

  final ReminderRepository _reminders;
  final NotificationScheduler _scheduler;
  final Clock _clock;
  final ReminderMessages _messages;
  final DateTime Function(DateTime localWallTime) _toInstant;

  Future<Result<SyncResult>> call() async {
    final List<Reminder> reminders;
    switch (await _reminders.getReminders()) {
      case Success(:final value):
        reminders = value;
      case Err(:final failure):
        return Err(failure);
    }

    final now = _clock.now();
    final desired = <int, ScheduledNotification>{
      for (final r in reminders)
        if (r.statusAt(now) == ReminderStatus.upcoming)
          r.notificationId: notificationFor(r),
    };

    final pending = await _scheduler.pending();
    final pendingById = {for (final n in pending ?? const []) n.id: n};

    var cancelled = 0;
    // If pending can't be read, nothing is cancelled; scheduling below
    // still replaces by id, so no duplicates appear.
    for (final id in pendingById.keys) {
      if (!desired.containsKey(id)) {
        await _scheduler.cancel(id);
        cancelled++;
      }
    }

    var scheduled = 0, unchanged = 0, failed = 0;
    for (final notification in desired.values) {
      if (pendingById[notification.id] == notification) {
        unchanged++;
      } else if (await _scheduler.schedule(notification)) {
        scheduled++;
      } else {
        failed++;
      }
    }
    return Success(
      SyncResult(
        scheduled: scheduled,
        cancelled: cancelled,
        unchanged: unchanged,
        failed: failed,
      ),
    );
  }

  /// The notification for an upcoming [reminder].
  ScheduledNotification notificationFor(Reminder reminder) =>
      ScheduledNotification(
        id: reminder.notificationId,
        title: _messages.title(reminder),
        body: _messages.body(reminder),
        fireAt: _toInstant(reminder.fireAt!),
        reminderId: reminder.id,
        itemId: reminder.itemId,
      );
}
