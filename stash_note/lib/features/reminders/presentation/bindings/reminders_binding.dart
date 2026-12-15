import 'package:get/get.dart';

import '../../../items/domain/usecases/watch_item_changes.dart';
import '../../domain/usecases/set_reminder_enabled.dart';
import '../../domain/usecases/simple_reminder_use_cases.dart';
import '../controllers/reminders_controller.dart';

class RemindersBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => RemindersController(
        getReminders: GetReminders(Get.find()),
        setEnabled: SetReminderEnabled(Get.find(), Get.find()),
        watchReminderChanges: WatchReminderChanges(Get.find()),
        watchItemChanges: WatchItemChanges(Get.find()),
        getPermission: GetNotificationPermission(Get.find()),
        requestPermission: RequestNotificationPermission(Get.find()),
        clock: Get.find(),
      ),
    );
  }
}
