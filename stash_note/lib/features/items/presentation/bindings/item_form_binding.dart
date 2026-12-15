import 'package:get/get.dart';

import '../../../../core/state/route_tag.dart';

import '../../../categories/domain/usecases/get_categories.dart';
import '../../../locations/domain/usecases/get_rooms.dart';
import '../../domain/usecases/create_item.dart';
import '../../domain/usecases/delete_item.dart';
import '../../domain/usecases/get_item.dart';
import '../../domain/usecases/update_item.dart';
import '../controllers/item_form_controller.dart';

class ItemFormBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      tag: RouteTag.next(),
      () => ItemFormController(
        getCategories: GetCategories(Get.find()),
        getRooms: GetRooms(Get.find()),
        getItem: GetItem(Get.find()),
        createItem: CreateItem(Get.find(), Get.find()),
        updateItem: UpdateItem(Get.find(), Get.find()),
        deleteItem: DeleteItem(Get.find()),
        photoPicker: Get.find(),
        clock: Get.find(),
        itemId: ItemFormController.itemIdFromRoute(),
      ),
    );
  }
}
