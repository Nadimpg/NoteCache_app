import '../../../../core/error/result.dart';
import '../entities/category.dart';
import '../entities/category_summary.dart';

abstract interface class CategoryRepository {
  /// All categories, alphabetically.
  Future<Result<List<Category>>> getCategories();

  /// Categories that contain items, most items first, followed by an
  /// "uncategorized" entry when some items have no category.
  Future<Result<List<CategorySummary>>> getCategorySummaries();
}
