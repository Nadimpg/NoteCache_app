import '../entities/scheduled_notification.dart';

/// The device's local notification system. Implementations never throw:
/// failures are logged and reported through return values.
abstract interface class NotificationScheduler {
  /// Notifications currently scheduled by this app, or `null` if they
  /// can't be read.
  Future<List<ScheduledNotification>?> pending();

  /// Schedules [notification], replacing any with the same id. Returns
  /// `false` if the system refused.
  Future<bool> schedule(ScheduledNotification notification);

  Future<void> cancel(int id);

  Future<NotificationPermission> permission();

  /// Asks the user (Android 13+). Returns the resulting permission.
  Future<NotificationPermission> requestPermission();

  /// Taps on reminder notifications while the app runs.
  Stream<NotificationTap> get taps;

  /// The tap that launched the app, if any.
  Future<NotificationTap?> launchTap();
}
