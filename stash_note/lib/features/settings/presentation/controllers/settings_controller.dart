import 'dart:async';

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/result.dart';
import '../../../../core/state/ui_message_mixin.dart';
import '../../../reminders/domain/entities/scheduled_notification.dart';
import '../../../reminders/domain/usecases/simple_reminder_use_cases.dart';
import '../../domain/entities/app_info.dart';
import '../../domain/usecases/app_platform_use_cases.dart';

/// Message when notifications stay off after asking (Android only asks
/// twice; after that the system settings page is the only way).
const notificationsStillOffMessage =
    'Notifications are still off. Tap “Android notification settings” to '
    'turn them on.';

/// Shown in place of the version when it can't be read.
const versionUnavailableLabel = 'Not available';

/// The Settings tab: notification status and app information. The theme
/// choice lives in the app-wide `ThemeController`.
class SettingsController extends GetxController with UiMessageMixin {
  SettingsController({
    required this._getAppInfo,
    required this._getPermission,
    required this._requestPermission,
    required this._openNotificationSettings,
  });

  final GetAppInfo _getAppInfo;
  final GetNotificationPermission _getPermission;
  final RequestNotificationPermission _requestPermission;
  final OpenNotificationSettings _openNotificationSettings;

  /// `null` while loading.
  final versionLabel = RxnString();

  /// `null` until known.
  final notificationPermission = Rxn<NotificationPermission>();

  final isRequestingPermission = false.obs;

  AppLifecycleListener? _lifecycle;

  bool get areNotificationsOff =>
      notificationPermission.value == NotificationPermission.denied;

  @override
  void onInit() {
    super.onInit();
    unawaited(loadAppInfo());
    unawaited(refreshPermission());
  }

  @override
  void onReady() {
    super.onReady();
    // Back from Android settings: the permission may have changed.
    _lifecycle = AppLifecycleListener(onResume: refreshPermission);
  }

  @override
  void onClose() {
    _lifecycle?.dispose();
    super.onClose();
  }

  Future<void> loadAppInfo() async {
    versionLabel.value = switch (await _getAppInfo()) {
      Success<AppInfo>(:final value) => value.label,
      Err() => versionUnavailableLabel,
    };
  }

  Future<void> refreshPermission() async {
    notificationPermission.value = await _getPermission();
  }

  /// Asks for the notification permission (Android 13+).
  Future<void> allowNotifications() async {
    if (isRequestingPermission.value) return;
    isRequestingPermission.value = true;
    final result = await _requestPermission();
    isRequestingPermission.value = false;
    notificationPermission.value = result;
    if (result == NotificationPermission.denied) {
      showMessage(notificationsStillOffMessage);
    }
  }

  Future<void> openNotificationSettings() async {
    if (await _openNotificationSettings() case Err(:final failure)) {
      showMessage(failure.message);
    }
  }
}
