import '../../../categories/domain/entities/category_summary.dart';
import '../../../items/domain/entities/item_summary.dart';

/// Everything the home dashboard shows, loaded in one go.
class DashboardSummary {
  const DashboardSummary({
    required this.totalItems,
    required this.favoriteCount,
    required this.categories,
    required this.recentItems,
    required this.favoriteItems,
  });

  final int totalItems;
  final int favoriteCount;
  final List<CategorySummary> categories;
  final List<ItemSummary> recentItems;
  final List<ItemSummary> favoriteItems;

  bool get isEmpty => totalItems == 0;

  /// Number of real categories in use (excludes "no category").
  int get usedCategoryCount =>
      categories.where((c) => !c.isUncategorized).length;
}
