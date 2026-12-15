import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../categories/domain/repositories/category_repository.dart';
import '../../../items/domain/entities/item_query.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../entities/dashboard_summary.dart';

/// Loads the dashboard's figures and lists in parallel. Fails if any part
/// fails, so the screen never shows half-loaded data.
class GetDashboardSummary implements UseCase<DashboardSummary, NoParams> {
  const GetDashboardSummary(this._items, this._categories);

  final ItemRepository _items;
  final CategoryRepository _categories;

  static const int recentLimit = 5;
  static const int favoritesLimit = 5;

  @override
  Future<Result<DashboardSummary>> call([NoParams _ = const NoParams()]) async {
    final (total, favoriteCount, categories, recent, favorites) = await (
      _items.countItems(),
      _items.countItems(favoritesOnly: true),
      _categories.getCategorySummaries(),
      _items.getItemSummaries(const ItemQuery(limit: recentLimit)),
      _items.getItemSummaries(
        const ItemQuery(favoritesOnly: true, limit: favoritesLimit),
      ),
    ).wait;

    for (final Result<Object?> r in [
      total,
      favoriteCount,
      categories,
      recent,
      favorites,
    ]) {
      if (r case Err(:final failure)) return Err(failure);
    }
    return Success(
      DashboardSummary(
        totalItems: total.valueOrNull!,
        favoriteCount: favoriteCount.valueOrNull!,
        categories: categories.valueOrNull!,
        recentItems: recent.valueOrNull!,
        favoriteItems: favorites.valueOrNull!,
      ),
    );
  }
}
