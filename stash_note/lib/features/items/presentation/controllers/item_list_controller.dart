import 'dart:async';

import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/error/result.dart';
import '../../../../core/state/ui_message_mixin.dart';
import '../../../../core/state/view_state.dart';
import '../../domain/entities/item_query.dart';
import '../../domain/entities/item_summary.dart';
import '../../domain/usecases/get_item_summaries.dart';
import '../../domain/usecases/set_item_favorite.dart';
import '../../domain/usecases/watch_item_changes.dart';

/// Which items an [ItemListController] shows.
enum ItemListMode {
  all('all'),
  favorites('favorites');

  const ItemListMode(this.tag);

  /// GetX registration tag; one controller instance per mode.
  final String tag;
}

/// Backs the "All items" and "Favorites" tabs (one instance per mode).
class ItemListController extends GetxController with UiMessageMixin {
  ItemListController({
    required this.mode,
    required GetItemSummaries getItemSummaries,
    required SetItemFavorite setItemFavorite,
    required WatchItemChanges watchItemChanges,
  }) : _getItems = getItemSummaries,
       _setFavorite = setItemFavorite,
       _watchChanges = watchItemChanges;

  final ItemListMode mode;
  final GetItemSummaries _getItems;
  final SetItemFavorite _setFavorite;
  final WatchItemChanges _watchChanges;

  final state = Rx<ViewState<List<ItemSummary>>>(const ViewLoading());
  StreamSubscription<void>? _changes;
  int _loadId = 0;

  @override
  void onInit() {
    super.onInit();
    load();
    _changes = _watchChanges().listen((_) => load(silent: true));
  }

  @override
  void onClose() {
    _changes?.cancel();
    super.onClose();
  }

  /// Loads the list. [silent] keeps current content visible while
  /// refreshing after a change.
  Future<void> load({bool silent = false}) async {
    final id = ++_loadId;
    if (!silent || state.value is! ViewSuccess) {
      state.value = const ViewLoading();
    }
    final result = await _getItems(
      ItemQuery(
        favoritesOnly: mode == ItemListMode.favorites,
        sort: ItemSort.nameAscending,
      ),
    );
    if (id != _loadId) return; // a newer load is in flight
    state.value = switch (result) {
      Success(:final value) when value.isEmpty => const ViewEmpty(),
      Success(:final value) => ViewSuccess(value),
      Err(:final failure) => ViewError(failure),
    };
  }

  Future<void> toggleFavorite(String id, {required bool isFavorite}) async {
    final result = await _setFavorite(
      SetItemFavoriteParams(id, isFavorite: isFavorite),
    );
    if (result case Err(:final failure)) showMessage(failure.message);
  }

  void openItem(String id) =>
      Get.toNamed(AppRoutes.itemForm, parameters: {AppRoutes.itemIdParam: id});

  void addItem() => Get.toNamed(AppRoutes.itemForm);

  /// Opens search; from the favorites tab with the favorites filter on.
  void openSearch() => Get.toNamed(
    AppRoutes.search,
    parameters: mode == ItemListMode.favorites
        ? const {AppRoutes.favoritesParam: '1'}
        : null,
  );
}
