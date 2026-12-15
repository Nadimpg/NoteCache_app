import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stash_note/core/database/app_database.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  test('creates every table of the current schema', () async {
    final rows = await database.db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%'",
    );
    expect(rows.map((r) => r['name']).toSet(), {
      'locations',
      'categories',
      'items',
      'item_images',
      'tags',
      'item_tags',
      'item_events',
      'settings',
      'reminders',
    });
    expect(await database.db.getVersion(), AppDatabase.schemaVersion);
  });

  test('foreign keys are enforced', () async {
    final rows = await database.db.rawQuery('PRAGMA foreign_keys');
    expect(rows.first.values.first, 1);
    await expectLater(
      database.db.insert('items', {
        'id': 'x',
        'name': 'Drill',
        'category_id': 'missing',
        'created_at': 0,
        'updated_at': 0,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('seeds default categories', () async {
    final rows = await database.db.query('categories', orderBy: 'name');
    expect(rows.map((r) => r['name']), [
      'Clothing',
      'Documents',
      'Electronics',
      'Kitchen',
      'Other',
      'Personal',
      'Tools',
    ]);
    expect(rows.every((r) => r['is_default'] == 1), isTrue);
  });

  test('constraints reject invalid rows', () async {
    Future<void> insertItem(Map<String, Object?> extra) => database.db.insert(
      'items',
      {'id': 'i', 'name': 'x', 'created_at': 0, 'updated_at': 0, ...extra},
    );
    await expectLater(
      insertItem({'name': '   '}),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      insertItem({'quantity': -1}),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      database.db.insert('categories', {
        'id': 'dup',
        'name': 'tools',
        'created_at': 0,
        'updated_at': 0,
      }),
      throwsA(isA<DatabaseException>()),
      reason: 'category names are unique, case-insensitively',
    );
  });

  test('root location names are unique despite NULL parent', () async {
    Future<void> add(String id) => database.db.insert('locations', {
      'id': id,
      'name': 'Home',
      'created_at': 0,
      'updated_at': 0,
    });
    await add('a');
    await expectLater(add('b'), throwsA(isA<DatabaseException>()));
  });
}
