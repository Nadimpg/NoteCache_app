import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/services/logger_service.dart';
import '../../domain/entities/scheduled_notification.dart';
import '../../domain/repositories/notification_scheduler.dart';
import '../models/notification_payload.dart';

/// [NotificationScheduler] backed by `flutter_local_notifications`.
///
/// * Instants are passed in UTC, so the alarm fires at the exact moment
///   `SyncReminders` computed (it recomputes them after time zone changes).
/// * Inexact, idle-allowed alarms: day-level reminders don't need the
///   restricted exact-alarm permission. Android may deliver them a few
///   minutes late.
/// * Scheduled notifications survive reboots via the plugin's boot
///   receiver (declared in AndroidManifest.xml).
class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler(
    this._logger, {
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const channelId = 'reminders';
  static const channelName = 'Reminders';
  static const channelDescription = 'Warranty, expiry and your own reminders';

  /// `android/app/src/main/res/drawable/ic_stat_reminder.xml` (kept from
  /// resource shrinking by `res/raw/keep.xml`).
  static const smallIcon = 'ic_stat_reminder';

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  final LoggerService _logger;
  final _taps = StreamController<NotificationTap>.broadcast();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Call once at startup, before any other method.
  Future<void> initialize() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(smallIcon),
        ),
        onDidReceiveNotificationResponse: (response) {
          if (NotificationPayload.tap(response.payload) case final tap?) {
            _taps.add(tap);
          }
        },
      );
    } catch (e, s) {
      _logger.error('Notification plugin initialization failed', e, s);
    }
  }

  @override
  Stream<NotificationTap> get taps => _taps.stream;

  @override
  Future<NotificationTap?> launchTap() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      return NotificationPayload.tap(details.notificationResponse?.payload);
    } catch (e, s) {
      _logger.error('Reading notification launch details failed', e, s);
      return null;
    }
  }

  @override
  Future<List<ScheduledNotification>?> pending() async {
    try {
      final requests = await _plugin.pendingNotificationRequests();
      return [
        for (final r in requests)
          NotificationPayload.decode(
            id: r.id,
            title: r.title,
            body: r.body,
            payload: r.payload,
          ),
      ];
    } catch (e, s) {
      _logger.error('Reading pending notifications failed', e, s);
      return null;
    }
  }

  @override
  Future<bool> schedule(ScheduledNotification notification) async {
    try {
      await _plugin.zonedSchedule(
        id: notification.id,
        scheduledDate: tz.TZDateTime.from(notification.fireAt, tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: notification.title,
        body: notification.body,
        payload: NotificationPayload.encode(notification),
      );
      return true;
    } catch (e, s) {
      _logger.error('Scheduling notification ${notification.id} failed', e, s);
      return false;
    }
  }

  @override
  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (e, s) {
      _logger.error('Cancelling notification $id failed', e, s);
    }
  }

  @override
  Future<NotificationPermission> permission() async {
    try {
      final android = _android;
      if (android == null) return NotificationPermission.granted;
      final enabled = await android.areNotificationsEnabled() ?? false;
      return enabled
          ? NotificationPermission.granted
          : NotificationPermission.denied;
    } catch (e, s) {
      _logger.error('Reading notification permission failed', e, s);
      return NotificationPermission.denied;
    }
  }

  @override
  Future<NotificationPermission> requestPermission() async {
    try {
      await _android?.requestNotificationsPermission();
    } catch (e, s) {
      _logger.error('Requesting notification permission failed', e, s);
    }
    return permission();
  }
}
