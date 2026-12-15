import 'package:get/get.dart';

import '../../../dashboard/domain/usecases/get_dashboard_summary.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../items/domain/usecases/get_item_summaries.dart';
import '../../../items/domain/usecases/set_item_favorite.dart';
import '../../../items/domain/usecases/watch_item_changes.dart';
import '../../../items/presentation/controllers/item_list_controller.dart';
import '../../../reminders/domain/usecases/simple_reminder_use_cases.dart';
import '../../../settings/domain/usecases/app_platform_use_cases.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/shell_controller.dart';

/// Registers the shell and all tab controllers once, so tab state survives
/// switching. (Settings also uses the app-wide `ThemeController`.)
class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(ShellController.new);
    Get.lazyPut(
      () => DashboardController(
        getSummary: GetDashboardSummary(Get.find(), Get.find()),
        setFavorite: SetItemFavorite(Get.find()),
        watchChanges: WatchItemChanges(Get.find()),
        clock: Get.find(),
      ),
    );
    for (final mode in ItemListMode.values) {
      Get.lazyPut(
        () => ItemListController(
          mode: mode,
          getItemSummaries: GetItemSummaries(Get.find()),
          setItemFavorite: SetItemFavorite(Get.find()),
          watchItemChanges: WatchItemChanges(Get.find()),
        ),
        tag: mode.tag,
      );
    }
    Get.lazyPut(
      () => SettingsController(
        getAppInfo: GetAppInfo(Get.find()),
        getPermission: GetNotificationPermission(Get.find()),
        requestPermission: RequestNotificationPermission(Get.find()),
        openNotificationSettings: OpenNotificationSettings(Get.find()),
      ),
    );
  }
}
