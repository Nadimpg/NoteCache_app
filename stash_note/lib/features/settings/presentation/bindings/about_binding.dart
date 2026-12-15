import 'package:get/get.dart';

import '../../domain/usecases/app_platform_use_cases.dart';
import '../controllers/about_controller.dart';

class AboutBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => AboutController(getAppInfo: GetAppInfo(Get.find())));
  }
}
