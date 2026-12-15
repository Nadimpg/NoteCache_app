import 'package:get/get.dart';

import '../../domain/usecases/backup_use_cases.dart';
import '../controllers/backup_controller.dart';

class BackupBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => BackupController(
        exportBackup: ExportBackup(Get.find(), Get.find()),
        chooseBackup: ChooseBackup(Get.find(), Get.find()),
        restoreBackup: RestoreBackup(
          Get.find(),
          Get.find(),
          Get.find(),
          Get.find(),
        ),
        cancelRestore: CancelRestore(Get.find()),
      ),
    );
  }
}
