import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stash_note/core/database/app_database.dart';

import '../../helpers/test_database.dart';

void main() {
  late Directory dir;

  setUp(() async {
    sqfliteFfiInit();
    dir = await Directory.systemTemp.createTemp('stashnote_migration_');
  });
  tearDown(() => dir.delete(recursive: true));

  Future<AppDatabase> open(String name, {int? version}) => AppDatabase.open(
    factory: databaseFactoryFfi,
    path: p.join(dir.path, name),
    clock: FakeClock(),
    ids: SequentialIds(),
    version: version ?? AppDatabase.schemaVersion,
  );

  Future<List<String>> columns(AppDatabase db, String table) async =>
      (await db.db.rawQuery('PRAGMA table_info($table)'))
          .map((r) => r['name']! as String)
          .toList()
        ..sort();

  Future<Set<String>> indexes(AppDatabase db) async => (await db.db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type = 'index' "
    "AND name NOT LIKE 'sqlite_%'",
  )).map((r) => r['name']! as String).toSet();

  test('v1 → v2 keeps data, adds date columns, matches fresh schema', () async {
    final v1 = await open('upgrade.db', version: 1);
    expect(await columns(v1, 'items'), isNot(contains('purchase_date')));
    await v1.db.insert('locations', {
      'id': 'loc',
      'name': 'Garage',
      'created_at': 1,
      'updated_at': 1,
    });
    await v1.db.insert('items', {
      'id': 'item',
      'name': 'Drill',
      'quantity': 2,
      'location_id': 'loc',
      'created_at': 1,
      'updated_at': 1,
    });
    await v1.close();

    final upgraded = await open('upgrade.db', version: 2);
    expect(await upgraded.db.getVersion(), 2);
    final row = (await upgraded.db.query('items')).single;
    expect(row['name'], 'Drill');
    expect(row['quantity'], 2);
    expect(row['location_id'], 'loc');
    expect(row['purchase_date'], isNull);
    expect(row['warranty_expires_on'], isNull);
    expect(row['expires_on'], isNull);
    expect(
      await upgraded.db.query('categories'),
      hasLength(7),
      reason: 'seeded categories are not duplicated',
    );

    final fresh = await open('fresh.db', version: 2);
    for (final table in ['items', 'locations', 'item_images', 'categories']) {
      expect(await columns(upgraded, table), await columns(fresh, table));
    }
    expect(await indexes(upgraded), await indexes(fresh));
    expect(await indexes(fresh), containsAll(['idx_items_expires']));

    await upgraded.close();
    await fresh.close();
  });

  test('data written after upgrade survives reopening', () async {
    final db = await open('reopen.db');
    await db.db.insert('items', {
      'id': 'item',
      'name': 'Milk',
      'expires_on': '2026-12-20',
      'created_at': 1,
      'updated_at': 1,
    });
    await db.close();
    final again = await open('reopen.db');
    expect((await again.db.query('items')).single['expires_on'], '2026-12-20');
    await again.close();
  });
}
