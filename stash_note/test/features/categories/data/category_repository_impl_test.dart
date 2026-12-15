import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/core/database/app_database.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/features/categories/data/datasources/category_local_data_source.dart';
import 'package:stash_note/features/categories/data/repositories/category_repository_impl.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late CategoryRepositoryImpl repo;

  setUp(() async {
    database = await openTestDatabase();
    repo = CategoryRepositoryImpl(
      CategoryLocalDataSource(database),
      const LoggerService(),
    );
  });
  tearDown(() => database.close());

  Future<String> categoryId(String name) async =>
      (await database.db.query(
            'categories',
            where: 'name = ?',
            whereArgs: [name],
          )).first['id']!
          as String;

  var n = 0;
  Future<void> addItem({String? categoryId, bool archived = false}) =>
      database.db.insert('items', {
        'id': 'item-${n++}',
        'name': 'Item $n',
        'category_id': categoryId,
        'is_archived': archived ? 1 : 0,
        'created_at': 0,
        'updated_at': 0,
      });

  test('categories are alphabetical', () async {
    final names = (await repo.getCategories()).valueOrNull!.map((c) => c.name);
    expect(names.first, 'Clothing');
    expect(names.last, 'Tools');
  });

  test('summaries: empty when there are no items', () async {
    expect((await repo.getCategorySummaries()).valueOrNull, isEmpty);
  });

  test('summaries: counts, order, uncategorized, archived excluded', () async {
    final tools = await categoryId('Tools');
    final docs = await categoryId('Documents');
    await addItem(categoryId: tools);
    await addItem(categoryId: tools);
    await addItem(categoryId: tools, archived: true);
    await addItem(categoryId: docs);
    await addItem();
    await addItem();

    final summaries = (await repo.getCategorySummaries()).valueOrNull!;
    expect(summaries.map((s) => (s.name, s.itemCount)).toList(), [
      ('Tools', 2),
      (null, 2), // ties: named categories first
      ('Documents', 1),
    ]);
    expect(summaries.where((s) => s.isUncategorized).single.itemCount, 2);
  });
}
