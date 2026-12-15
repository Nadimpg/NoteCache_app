import 'dart:async';

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/logger_service.dart';
import '../../domain/entities/scheduled_notification.dart';
import '../../domain/usecases/sync_reminders.dart';

/// Keeps scheduled notifications in step with saved reminders, for the
/// whole app lifetime.
///
/// Syncs at startup, whenever reminders or items change, and when the app
/// returns to the foreground (which catches time zone and clock changes
/// made in system settings). Requests made while a sync runs are coalesced
/// into one follow-up sync.
///
/// Also opens the right screen when a reminder notification is tapped.
class ReminderSyncService extends GetxService with WidgetsBindingObserver {
  ReminderSyncService({
    required this._sync,
    required this._triggers,
    required this._taps,
    required this._launchTap,
    required this._logger,
    void Function(NotificationTap tap)? open,
  }) : _open = open ?? _openScreen;

  final Future<Result<SyncResult>> Function() _sync;
  final List<Stream<void>> _triggers;
  final Stream<NotificationTap> _taps;
  final Future<NotificationTap?> Function() _launchTap;
  final LoggerService _logger;
  final void Function(NotificationTap tap) _open;

  final _subscriptions = <StreamSubscription<Object?>>[];
  Future<void>? _running;
  bool _syncAgain = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    for (final trigger in _triggers) {
      _subscriptions.add(trigger.listen((_) => unawaited(requestSync())));
    }
    _subscriptions.add(_taps.listen(_open));
    unawaited(requestSync());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(requestSync());
  }

  /// Runs a sync, or — if one is running — one more right after it.
  /// Completes when the reminders are in sync.
  Future<void> requestSync() {
    if (_running case final running?) {
      _syncAgain = true;
      return running;
    }
    return _running = _syncLoop();
  }

  Future<void> _syncLoop() async {
    try {
      do {
        _syncAgain = false;
        switch (await _sync()) {
          case Success(:final value):
            if (value.failed > 0) {
              _logger.warning('Reminder sync incomplete: $value');
            } else {
              _logger.info('Reminders synced: $value');
            }
          case Err(:final failure):
            _logger.warning('Reminder sync failed: ${failure.message}');
        }
      } while (_syncAgain);
    } finally {
      _running = null;
    }
  }

  /// Opens the screen for the notification that launched the app, if any.
  /// Call after `runApp`.
  Future<void> openLaunchTap() async {
    final tap = await _launchTap();
    if (tap == null) return;
    await WidgetsBinding.instance.endOfFrame;
    _open(tap);
  }

  static void _openScreen(NotificationTap tap) {
    if (tap.itemId case final itemId?) {
      Get.toNamed<bool>(
        AppRoutes.itemForm,
        parameters: {AppRoutes.itemIdParam: itemId},
      );
    } else {
      Get.toNamed<bool>(
        AppRoutes.reminderForm,
        parameters: {AppRoutes.reminderIdParam: tap.reminderId},
      );
    }
  }
}
