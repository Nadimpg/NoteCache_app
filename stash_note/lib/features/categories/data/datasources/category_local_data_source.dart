import '../../../../core/database/app_database.dart';
import '../../../../core/database/db_errors.dart';
import '../../../../core/database/tables.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/category_summary.dart';
import '../models/category_model.dart';

class CategoryLocalDataSource {
  const CategoryLocalDataSource(this._database);

  final AppDatabase _database;

  Future<List<Category>> getCategories() => runDb(() async {
    final rows = await _database.db.query(
      Tables.categories,
      orderBy: '${Cols.name} COLLATE NOCASE',
    );
    return rows.map(CategoryModel.fromMap).toList();
  });

  Future<List<CategorySummary>> getCategorySummaries() => runDb(() async {
    // Subquery + WHERE instead of HAVING-without-GROUP-BY, which older
    // Android SQLite versions reject.
    final rows = await _database.db.rawQuery('''
      SELECT * FROM (
        SELECT c.id, c.name, c.icon, COUNT(i.id) AS item_count
        FROM ${Tables.categories} c
        JOIN ${Tables.items} i ON i.category_id = c.id AND i.is_archived = 0
        GROUP BY c.id
        UNION ALL
        SELECT NULL, NULL, NULL, COUNT(*)
        FROM ${Tables.items}
        WHERE category_id IS NULL AND is_archived = 0
      )
      WHERE item_count > 0
      ORDER BY item_count DESC, name IS NULL, name COLLATE NOCASE
    ''');
    return rows.map(CategoryModel.summaryFromMap).toList();
  });
}
