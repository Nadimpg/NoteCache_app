import 'dart:async';

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/error/result.dart';
import '../../../../core/state/ui_message_mixin.dart';
import '../../../../core/state/view_state.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../items/domain/entities/item_query.dart';
import '../../../items/domain/entities/item_summary.dart';
import '../../../items/domain/usecases/set_item_favorite.dart';
import '../../../items/domain/usecases/watch_item_changes.dart';
import '../../../locations/domain/entities/room.dart';
import '../../../locations/domain/usecases/get_rooms.dart';
import '../../domain/entities/search_criteria.dart';
import '../../domain/usecases/search_items.dart';

/// Search and filter screen. (Named to avoid clashing with Material's
/// `SearchController`.)
///
/// Queries run only when [criteria] actually changes: typing is debounced,
/// filter taps apply at once, and criteria equal to the last search are
/// skipped, so the same search never hits the database twice. Item
/// changes elsewhere trigger a silent refresh.
class ItemSearchController extends GetxController with UiMessageMixin {
  ItemSearchController({
    required this._searchItems,
    required this._setFavorite,
    required this._watchChanges,
    required this._getCategories,
    required this._getRooms,
    SearchCriteria initialCriteria = const SearchCriteria(),
  }) : criteria = Rx(initialCriteria);

  final SearchItems _searchItems;
  final SetItemFavorite _setFavorite;
  final WatchItemChanges _watchChanges;
  final GetCategories _getCategories;
  final GetRooms _getRooms;

  static const debounceDuration = Duration(milliseconds: 300);

  final textController = TextEditingController();

  /// Raw text as typed (drives the clear button without waiting for the
  /// debounce).
  final typedText = ''.obs;

  final Rx<SearchCriteria> criteria;

  /// Filter choices.
  final categories = <Category>[].obs;
  final rooms = <Room>[].obs;

  /// `ViewEmpty` while [criteria] is empty means "nothing to search yet".
  final state = Rx<ViewState<List<ItemSummary>>>(const ViewEmpty());

  final _workers = <Worker>[];
  StreamSubscription<void>? _changes;
  int _searchId = 0;

  /// Criteria of the latest search, to skip repeats.
  SearchCriteria? _lastSearched;

  @override
  void onInit() {
    super.onInit();
    _workers
      ..add(
        debounce(
          typedText,
          (text) => criteria.value = criteria.value.withText(text),
          time: debounceDuration,
        ),
      )
      ..add(ever(criteria, _onCriteriaChanged));
    _changes = _watchChanges().listen((_) {
      search(silent: true);
      _loadRooms(); // saving an item may have created a room
    });
    _loadCategories();
    _loadRooms();
    if (!criteria.value.isEmpty) search();
  }

  @override
  void onClose() {
    for (final worker in _workers) {
      worker.dispose();
    }
    _changes?.cancel();
    textController.dispose();
    super.onClose();
  }

  // ─── Options ────────────────────────────────────────────────────────

  Future<void> _loadCategories() async {
    if (await _getCategories() case Success(:final value)) {
      categories.assignAll(value);
    }
  }

  Future<void> _loadRooms() async {
    if (await _getRooms() case Success(:final value)) rooms.assignAll(value);
  }

  /// Chip label for the current category filter.
  String get categoryLabel => switch (criteria.value.category) {
    AnyCategory() => 'Category',
    NoCategory() => 'No category',
    InCategory(:final id) =>
      categories.firstWhereOrNull((c) => c.id == id)?.name ?? 'Category',
  };

  /// Chip label for the current room filter.
  String get roomLabel {
    final id = criteria.value.roomId;
    if (id == null) return 'Room';
    return rooms.firstWhereOrNull((r) => r.id == id)?.name ?? 'Room';
  }

  // ─── Input ──────────────────────────────────────────────────────────

  void onTextChanged(String value) => typedText.value = value;

  /// Searches now instead of waiting for the debounce.
  void submitText() =>
      criteria.value = criteria.value.withText(textController.text);

  void clearText() {
    textController.clear();
    typedText.value = '';
    criteria.value = criteria.value.withText('');
  }

  void setCategory(CategoryFilter value) =>
      criteria.value = criteria.value.withCategory(value);

  void setRoom(String? roomId) =>
      criteria.value = criteria.value.withRoom(roomId);

  void setFavoritesOnly(bool value) =>
      criteria.value = criteria.value.withFavoritesOnly(value);

  void setSort(ItemSort value) =>
      criteria.value = criteria.value.withSort(value);

  void clearFilters() => criteria.value = criteria.value.withoutFilters();

  // ─── Search ─────────────────────────────────────────────────────────

  void _onCriteriaChanged(SearchCriteria value) {
    if (value != _lastSearched) search();
  }

  /// Runs the current [criteria]. Existing results stay visible until the
  /// new ones arrive; [silent] refreshes also keep them on error.
  Future<void> search({bool silent = false}) async {
    final current = criteria.value;
    final id = ++_searchId;
    _lastSearched = current;
    if (current.isEmpty) {
      state.value = const ViewEmpty();
      return;
    }
    final hasResults = state.value is ViewSuccess;
    if (!hasResults && !silent) state.value = const ViewLoading();

    final result = await _searchItems(current);
    if (id != _searchId) return; // superseded by a newer search

    switch (result) {
      case Success(:final value):
        state.value = value.isEmpty ? const ViewEmpty() : ViewSuccess(value);
      case Err(:final failure) when silent && hasResults:
        showMessage(failure.message);
      case Err(:final failure):
        state.value = ViewError(failure);
    }
  }

  Future<void> toggleFavorite(String id, {required bool isFavorite}) async {
    final result = await _setFavorite(
      SetItemFavoriteParams(id, isFavorite: isFavorite),
    );
    if (result case Err(:final failure)) showMessage(failure.message);
  }

  void openItem(String id) =>
      Get.toNamed(AppRoutes.itemForm, parameters: {AppRoutes.itemIdParam: id});

  /// Filters preset by the route (e.g. a dashboard category card).
  static SearchCriteria criteriaFromRoute(Map<String, String?> parameters) {
    final category = switch (parameters[AppRoutes.categoryParam]) {
      null || '' => const AnyCategory(),
      AppRoutes.noCategoryValue => const NoCategory(),
      final id => InCategory(id),
    };
    return SearchCriteria(
      category: category,
      favoritesOnly: parameters[AppRoutes.favoritesParam] == '1',
    );
  }
}
