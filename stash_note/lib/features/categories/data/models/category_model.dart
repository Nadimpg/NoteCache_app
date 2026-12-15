import '../../../../core/database/tables.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/category_summary.dart';

abstract final class CategoryModel {
  static Category fromMap(Map<String, Object?> map) => Category(
    id: map[Cols.id]! as String,
    name: map[Cols.name]! as String,
    iconKey: map[Cols.icon] as String?,
    isDefault: map[CategoryCols.isDefault] == 1,
  );

  static CategorySummary summaryFromMap(Map<String, Object?> map) =>
      CategorySummary(
        categoryId: map[Cols.id] as String?,
        name: map[Cols.name] as String?,
        iconKey: map[Cols.icon] as String?,
        itemCount: map['item_count']! as int,
      );
}
