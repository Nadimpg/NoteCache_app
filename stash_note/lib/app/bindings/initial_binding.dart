import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/services/image_storage_service.dart';
import '../../core/services/logger_service.dart';
import '../../core/services/photo_picker.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../../features/backup/data/datasources/backup_local_data_source.dart';
import '../../features/backup/data/repositories/backup_repository_impl.dart';
import '../../features/backup/data/services/file_picker_backup_gateway.dart';
import '../../features/backup/domain/repositories/backup_file_gateway.dart';
import '../../features/backup/domain/repositories/backup_repository.dart';
import '../../features/categories/data/datasources/category_local_data_source.dart';
import '../../features/categories/data/repositories/category_repository_impl.dart';
import '../../features/categories/domain/repositories/category_repository.dart';
import '../../features/items/data/datasources/item_local_data_source.dart';
import '../../features/items/data/repositories/item_repository_impl.dart';
import '../../features/items/domain/repositories/item_repository.dart';
import '../../features/locations/data/datasources/location_local_data_source.dart';
import '../../features/locations/data/repositories/location_repository_impl.dart';
import '../../features/locations/domain/repositories/location_repository.dart';
import '../../features/items/domain/usecases/watch_item_changes.dart';
import '../../features/reminders/data/datasources/reminder_local_data_source.dart';
import '../../features/reminders/data/repositories/reminder_repository_impl.dart';
import '../../features/reminders/data/services/local_notification_scheduler.dart';
import '../../features/reminders/domain/repositories/notification_scheduler.dart';
import '../../features/reminders/domain/repositories/reminder_repository.dart';
import '../../features/reminders/domain/usecases/simple_reminder_use_cases.dart';
import '../../features/reminders/domain/usecases/sync_reminders.dart';
import '../../features/reminders/presentation/services/reminder_sync_service.dart';
import '../../features/settings/data/datasources/settings_local_data_source.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/data/services/method_channel_app_platform_gateway.dart';
import '../../features/settings/domain/repositories/app_platform_gateway.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/domain/usecases/get_theme_preference.dart';
import '../../features/settings/domain/usecases/set_theme_preference.dart';
import '../../features/settings/presentation/controllers/theme_controller.dart';

/// App-lifetime dependencies. Repositories are singletons here because
/// several features share them (and the item change stream).
class InitialBinding extends Bindings {
  InitialBinding(this._database, this._images, this._scheduler);

  final AppDatabase _database;
  final ImageStorageService _images;

  /// Already initialized by `main.dart`.
  final LocalNotificationScheduler _scheduler;

  @override
  void dependencies() {
    const logger = LoggerService();
    const clock = Clock();
    const ids = IdGenerator();

    Get.put(_database, permanent: true);
    Get.put(logger, permanent: true);
    Get.put(clock, permanent: true);
    Get.put(ids, permanent: true);
    Get.put(_images, permanent: true);
    Get.put<PhotoPicker>(ImagePickerPhotoPicker(logger), permanent: true);

    final items = Get.put<ItemRepository>(
      ItemRepositoryImpl(
        ItemLocalDataSource(_database, ids, clock, _images.absolutePath),
        _images,
        logger,
      ),
      permanent: true,
    );
    Get.put<LocationRepository>(
      LocationRepositoryImpl(LocationLocalDataSource(_database), logger),
      permanent: true,
    );
    Get.put<CategoryRepository>(
      CategoryRepositoryImpl(CategoryLocalDataSource(_database), logger),
      permanent: true,
    );
    final settings = Get.put<SettingsRepository>(
      SettingsRepositoryImpl(SettingsLocalDataSource(_database), logger),
      permanent: true,
    );

    final scheduler = Get.put<NotificationScheduler>(
      _scheduler,
      permanent: true,
    );
    final reminders = Get.put<ReminderRepository>(
      ReminderRepositoryImpl(
        ReminderLocalDataSource(_database, ids, clock),
        logger,
      ),
      permanent: true,
    );
    Get.put<BackupRepository>(
      BackupRepositoryImpl(
        BackupLocalDataSource(_database, ids, clock),
        _images,
        clock,
        ids,
        logger,
        tempDirectory: getTemporaryDirectory,
      ),
      permanent: true,
    );
    Get.put<BackupFileGateway>(
      const FilePickerBackupGateway(logger),
      permanent: true,
    );

    // Starts syncing notifications right away (onInit).
    Get.put(
      ReminderSyncService(
        sync: SyncReminders(
          reminders,
          scheduler,
          clock,
          formatDate: DateFormat.yMMMd().format,
        ).call,
        triggers: [
          WatchReminderChanges(reminders)(),
          WatchItemChanges(items)(),
        ],
        taps: scheduler.taps,
        launchTap: scheduler.launchTap,
        logger: logger,
      ),
      permanent: true,
    );

    Get.put<AppPlatformGateway>(
      MethodChannelAppPlatformGateway(logger),
      permanent: true,
    );

    Get.put(
      ThemeController(
        getThemePreference: GetThemePreference(settings),
        setThemePreference: SetThemePreference(settings),
      ),
      permanent: true,
    );
  }
}
