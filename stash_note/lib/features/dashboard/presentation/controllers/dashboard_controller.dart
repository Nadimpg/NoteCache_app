import 'dart:async';

import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/error/result.dart';
import '../../../../core/state/ui_message_mixin.dart';
import '../../../../core/state/view_state.dart';
import '../../../../core/utils/clock.dart';
import '../../../items/domain/usecases/set_item_favorite.dart';
import '../../../items/domain/usecases/watch_item_changes.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/usecases/get_dashboard_summary.dart';

class DashboardController extends GetxController with UiMessageMixin {
  DashboardController({
    required this._getSummary,
    required this._setFavorite,
    required this._watchChanges,
    required this._clock,
  });

  final GetDashboardSummary _getSummary;
  final SetItemFavorite _setFavorite;
  final WatchItemChanges _watchChanges;
  final Clock _clock;

  final state = Rx<ViewState<DashboardSummary>>(const ViewLoading());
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

  /// Time-of-day greeting for the welcome header.
  String get greeting {
    final hour = _clock.now().hour;
    if (hour < 5) return 'Good evening';
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// e.g. "Monday, 14 December".
  String get dateLabel => DateFormat('EEEE, d MMMM').format(_clock.now());

  /// Loads the dashboard. [silent] keeps current content on screen while
  /// refreshing after a change elsewhere.
  Future<void> load({bool silent = false}) async {
    final id = ++_loadId;
    final hasContent = state.value is ViewSuccess || state.value is ViewEmpty;
    if (!silent || !hasContent) state.value = const ViewLoading();

    final result = await _getSummary();
    if (id != _loadId) return; // superseded by a newer load

    switch (result) {
      case Success(:final value):
        state.value = value.isEmpty ? const ViewEmpty() : ViewSuccess(value);
      case Err(:final failure) when silent && hasContent:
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

  void openSearch() => Get.toNamed(AppRoutes.search);

  /// Opens search filtered to a category (`null` = items without one).
  void openCategory(String? categoryId) => Get.toNamed(
    AppRoutes.search,
    parameters: {
      AppRoutes.categoryParam: categoryId ?? AppRoutes.noCategoryValue,
    },
  );

  void addItem() => Get.toNamed(AppRoutes.itemForm);

  void openItem(String id) =>
      Get.toNamed(AppRoutes.itemForm, parameters: {AppRoutes.itemIdParam: id});
}
