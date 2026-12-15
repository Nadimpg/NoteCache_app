import 'package:get/get.dart';

import '../../../categories/domain/usecases/get_categories.dart';
import '../../../items/domain/usecases/set_item_favorite.dart';
import '../../../items/domain/usecases/watch_item_changes.dart';
import '../../../locations/domain/usecases/get_rooms.dart';
import '../../domain/usecases/search_items.dart';
import '../controllers/item_search_controller.dart';

class SearchBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => ItemSearchController(
        searchItems: SearchItems(Get.find()),
        setFavorite: SetItemFavorite(Get.find()),
        watchChanges: WatchItemChanges(Get.find()),
        getCategories: GetCategories(Get.find()),
        getRooms: GetRooms(Get.find()),
        initialCriteria: ItemSearchController.criteriaFromRoute(Get.parameters),
      ),
    );
  }
}
