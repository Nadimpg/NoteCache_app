import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'app/bindings/initial_binding.dart';
import 'app/stash_note_app.dart';
import 'core/database/app_database.dart';
import 'core/services/image_storage_service.dart';
import 'core/services/logger_service.dart';
import 'core/services/picker_cache_cleaner.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/error_state_widget.dart';
import 'features/items/domain/usecases/clean_up_orphan_photos.dart';
import 'features/reminders/data/services/local_notification_scheduler.dart';
import 'features/reminders/presentation/services/reminder_sync_service.dart';
import 'features/settings/presentation/controllers/theme_controller.dart';

Future<void> main() async {
  const logger = LoggerService();

  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      logger.error('Flutter error', details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      logger.error('Uncaught platform error', error, stack);
      return true;
    };

    final AppDatabase database;
    final ImageStorageService images;
    try {
      database = await AppDatabase.open();
      images = await ImageStorageService.create();
    } catch (e, s) {
      logger.error('Could not open the database', e, s);
      runApp(const _StartupErrorApp());
      return;
    }

    // Never throws; without it reminders simply don't notify.
    final scheduler = LocalNotificationScheduler(logger);
    await scheduler.initialize();

    InitialBinding(database, images, scheduler).dependencies();
    // Remove photo files left behind by an interrupted save (background;
    // recent files are never touched).
    unawaited(CleanUpOrphanPhotos(Get.find())());
    // …and image_picker's temporary copies in the cache directory.
    unawaited(const PickerCacheCleaner(logger).sweepAppCache());
    // Load the saved theme before the first frame (no flash).
    await Get.find<ThemeController>().load();

    runApp(const StashNoteApp());
    // Opened from a reminder notification: show what it's about.
    unawaited(Get.find<ReminderSyncService>().openLaunchTap());
  }, (error, stack) => logger.error('Uncaught zone error', error, stack));
}

/// Shown only if local storage cannot be opened at all.
class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const Scaffold(
        body: ErrorStateWidget(
          title: 'StashNote couldn’t start',
          message:
              'Your saved data could not be opened. Please restart the app. '
              'If this keeps happening, free up some storage space.',
        ),
      ),
    );
  }
}
