import 'package:get/get.dart';

import '../../../../core/state/route_tag.dart';

import '../../../items/domain/usecases/get_item.dart';
import '../../domain/usecases/create_reminder.dart';
import '../../domain/usecases/simple_reminder_use_cases.dart';
import '../../domain/usecases/update_reminder.dart';
import '../controllers/reminder_form_controller.dart';

class ReminderFormBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      tag: RouteTag.next(),
      () => ReminderFormController(
        getReminder: GetReminder(Get.find()),
        getReminders: GetReminders(Get.find()),
        getItem: GetItem(Get.find()),
        createReminder: CreateReminder(Get.find(), Get.find(), Get.find()),
        updateReminder: UpdateReminder(Get.find(), Get.find(), Get.find()),
        deleteReminder: DeleteReminder(Get.find()),
        requestPermission: RequestNotificationPermission(Get.find()),
        clock: Get.find(),
        reminderId: ReminderFormController.reminderIdFromRoute(),
        itemId: ReminderFormController.itemIdFromRoute(),
      ),
    );
  }
}
