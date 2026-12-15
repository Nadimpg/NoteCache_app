import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder_input.dart';
import 'package:stash_note/features/reminders/domain/entities/scheduled_notification.dart';
import 'package:stash_note/features/reminders/domain/repositories/notification_scheduler.dart';
import 'package:stash_note/features/reminders/domain/repositories/reminder_repository.dart';

class MockReminderRepository extends Mock implements ReminderRepository {}

class MockNotificationScheduler extends Mock implements NotificationScheduler {}

/// In-memory stand-in for the device's notification scheduler. Like the
/// real one, scheduling an existing id replaces it.
class FakeNotificationScheduler implements NotificationScheduler {
  final Map<int, ScheduledNotification> scheduledById = {};
  final List<ScheduledNotification> scheduleCalls = [];
  final List<int> cancelCalls = [];
  final tapController = StreamController<NotificationTap>.broadcast();

  NotificationPermission currentPermission = NotificationPermission.granted;
  NotificationPermission permissionAfterRequest =
      NotificationPermission.granted;
  int requestCount = 0;

  /// Simulates a platform that can't list pending notifications.
  bool pendingUnavailable = false;

  /// Ids whose scheduling fails.
  final Set<int> failingIds = {};

  void resetCalls() {
    scheduleCalls.clear();
    cancelCalls.clear();
  }

  @override
  Future<List<ScheduledNotification>?> pending() async =>
      pendingUnavailable ? null : scheduledById.values.toList();

  @override
  Future<bool> schedule(ScheduledNotification notification) async {
    scheduleCalls.add(notification);
    if (failingIds.contains(notification.id)) return false;
    scheduledById[notification.id] = notification;
    return true;
  }

  @override
  Future<void> cancel(int id) async {
    cancelCalls.add(id);
    scheduledById.remove(id);
  }

  @override
  Future<NotificationPermission> permission() async => currentPermission;

  @override
  Future<NotificationPermission> requestPermission() async {
    requestCount++;
    return currentPermission = permissionAfterRequest;
  }

  @override
  Stream<NotificationTap> get taps => tapController.stream;

  @override
  Future<NotificationTap?> launchTap() async => null;
}

/// A reminder with sensible defaults for tests.
Reminder testReminder({
  String id = 'r1',
  int notificationId = 1,
  ReminderKind kind = ReminderKind.custom,
  String? itemId,
  String? itemName,
  String? title = 'Renew passport',
  DateTime? customDate,
  int leadDays = 0,
  DateTime? itemDate,
  int minuteOfDay = 9 * 60,
  bool isEnabled = true,
}) => Reminder(
  id: id,
  notificationId: notificationId,
  kind: kind,
  itemId: itemId,
  itemName: itemName,
  title: kind == ReminderKind.custom ? title : null,
  customDate: kind == ReminderKind.custom
      ? (customDate ?? DateTime(2026, 3, 10))
      : null,
  leadDays: leadDays,
  itemDate: itemDate,
  minuteOfDay: minuteOfDay,
  isEnabled: isEnabled,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void registerReminderFallbacks() {
  registerFallbackValue(const ReminderInput(kind: ReminderKind.custom));
}
