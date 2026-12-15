import 'dart:async';

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/error/result.dart';
import '../../../../core/state/ui_message_mixin.dart';
import '../../../../core/state/view_state.dart';
import '../../../../core/utils/clock.dart';
import '../../../items/domain/usecases/watch_item_changes.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/scheduled_notification.dart';
import '../../domain/usecases/group_reminders.dart';
import '../../domain/usecases/set_reminder_enabled.dart';
import '../../domain/usecases/simple_reminder_use_cases.dart';

/// Message shown when notifications stay blocked after asking.
const notificationsBlockedMessage =
    'Notifications are blocked. Turn them on in Android Settings › Apps › '
    'StashNote › Notifications.';

/// The reminders screen: all reminders by status, on/off switches and the
/// notification permission banner.
class RemindersController extends GetxController with UiMessageMixin {
  RemindersController({
    required this._getReminders,
    required this._setEnabled,
    required this._watchReminderChanges,
    required this._watchItemChanges,
    required this._getPermission,
    required this._requestPermission,
    required this._clock,
  });

  final GetReminders _getReminders;
  final SetReminderEnabled _setEnabled;
  final WatchReminderChanges _watchReminderChanges;
  final WatchItemChanges _watchItemChanges;
  final GetNotificationPermission _getPermission;
  final RequestNotificationPermission _requestPermission;
  final Clock _clock;

  final state = Rx<ViewState<ReminderGroups>>(const ViewLoading());

  /// `null` until known.
  final permission = Rxn<NotificationPermission>();

  /// Reminders whose switch is being saved.
  final busyIds = <String>{}.obs;

  final _subscriptions = <StreamSubscription<void>>[];
  AppLifecycleListener? _lifecycle;
  int _loadId = 0;

  bool get showPermissionBanner =>
      permission.value == NotificationPermission.denied;

  @override
  void onInit() {
    super.onInit();
    _subscriptions
      ..add(_watchReminderChanges().listen((_) => load(silent: true)))
      ..add(_watchItemChanges().listen((_) => load(silent: true)));
    load();
    refreshPermission();
  }

  @override
  void onReady() {
    super.onReady();
    // Back from system settings: permission may have changed, and time
    // has passed (statuses move from upcoming to past).
    _lifecycle = AppLifecycleListener(
      onResume: () {
        refreshPermission();
        load(silent: true);
      },
    );
  }

  @override
  void onClose() {
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    _lifecycle?.dispose();
    super.onClose();
  }

  /// Loads all reminders. [silent] keeps the current content on screen.
  Future<void> load({bool silent = false}) async {
    final id = ++_loadId;
    if (!silent || state.value is! ViewSuccess) {
      state.value = const ViewLoading();
    }
    final result = await _getReminders();
    if (id != _loadId) return;
    state.value = switch (result) {
      Success(:final value) when value.isEmpty => const ViewEmpty(),
      Success(:final value) => ViewSuccess(groupReminders(value, _clock.now())),
      Err(:final failure) => ViewError(failure),
    };
  }

  Future<void> refreshPermission() async {
    permission.value = await _getPermission();
  }

  Future<void> allowNotifications() async {
    final result = await _requestPermission();
    permission.value = result;
    if (result == NotificationPermission.denied) {
      showMessage(notificationsBlockedMessage);
    }
  }

  Future<void> toggle(Reminder reminder, {required bool isEnabled}) async {
    if (busyIds.contains(reminder.id)) return;
    busyIds.add(reminder.id);
    final result = await _setEnabled(
      SetReminderEnabledParams(reminder.id, isEnabled: isEnabled),
    );
    busyIds.remove(reminder.id);
    switch (result) {
      case Success() when isEnabled:
        if (await _requestPermission() == NotificationPermission.denied) {
          permission.value = NotificationPermission.denied;
          showMessage(
            'Reminder on, but notifications are off. Allow them to get '
            'reminded.',
          );
        } else {
          permission.value = NotificationPermission.granted;
        }
      case Success():
        break;
      case Err(:final failure):
        showMessage(failure.message);
    }
  }

  void openReminder(Reminder reminder) => Get.toNamed<bool>(
    AppRoutes.reminderForm,
    parameters: {AppRoutes.reminderIdParam: reminder.id},
  );

  void createReminder() => Get.toNamed<bool>(AppRoutes.reminderForm);
}
