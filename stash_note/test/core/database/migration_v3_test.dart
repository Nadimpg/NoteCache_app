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
    dir = await Directory.systemTemp.createTemp('stashnote_migration_v3_');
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

  Map<String, Object?> reminder(
    String id,
    int notificationId, {
    String kind = 'warranty',
    String? itemId = 'item',
  }) => {
    'id': id,
    'notification_id': notificationId,
    'kind': kind,
    'item_id': itemId,
    'created_at': 1,
    'updated_at': 1,
  };

  test('v2 → v3 keeps data, adds reminders, matches fresh schema', () async {
    final v2 = await open('upgrade.db', version: 2);
    await v2.db.insert('items', {
      'id': 'item',
      'name': 'Drill',
      'warranty_expires_on': '2026-06-01',
      'created_at': 1,
      'updated_at': 1,
    });
    await v2.close();

    final upgraded = await open('upgrade.db');
    expect(await upgraded.db.getVersion(), 3);
    expect(AppDatabase.schemaVersion, 3);
    final item = (await upgraded.db.query('items')).single;
    expect(item['name'], 'Drill');
    expect(item['warranty_expires_on'], '2026-06-01');
    expect(await upgraded.db.query('categories'), hasLength(7));

    await upgraded.db.insert('reminders', reminder('r1', 1));
    final row = (await upgraded.db.query('reminders')).single;
    expect(row['minute_of_day'], 540);
    expect(row['lead_days'], 0);
    expect(row['is_enabled'], 1);

    final fresh = await open('fresh.db');
    for (final table in ['reminders', 'items', 'locations']) {
      expect(await columns(upgraded, table), await columns(fresh, table));
    }
    expect(await indexes(upgraded), await indexes(fresh));
    expect(
      await indexes(fresh),
      containsAll(['idx_reminders_item', 'idx_reminders_item_kind']),
    );
    await upgraded.close();
    await fresh.close();
  });

  test('constraints protect reminder rows', () async {
    final db = await open('constraints.db');
    await db.db.insert('items', {
      'id': 'item',
      'name': 'Milk',
      'created_at': 1,
      'updated_at': 1,
    });
    await db.db.insert('reminders', reminder('r1', 1));

    Future<void> rejects(Map<String, Object?> row) => expectLater(
      db.db.insert('reminders', row),
      throwsA(isA<DatabaseException>()),
    );

    // Second warranty reminder for the same item.
    await rejects(reminder('r2', 2));
    // Duplicate notification id.
    await rejects(reminder('r3', 1, kind: 'expiry'));
    // Warranty reminder without item.
    await rejects(reminder('r4', 4, itemId: null));
    // Custom reminder without title/date.
    await rejects(reminder('r5', 5, kind: 'custom', itemId: null));
    // Unknown kind; missing item (FK).
    await rejects(reminder('r6', 6, kind: 'birthday'));
    await rejects(reminder('r7', 7, kind: 'expiry', itemId: 'nope'));
    // Time out of range.
    await rejects({
      ...reminder('r8', 8, kind: 'expiry'),
      'minute_of_day': 1440,
    });

    // Cascade with the item.
    await db.db.delete('items');
    expect(await db.db.query('reminders'), isEmpty);
    await db.close();
  });
}
