import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/db_errors.dart';
import '../../../../core/database/tables.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/backup_results.dart';
import '../../domain/entities/backup_snapshot.dart';

/// What a restore transaction changed.
class RestoreOutcome {
  const RestoreOutcome({
    required this.summary,
    required this.replacedPhotoPaths,
  });

  /// Counts, except photo counts (the repository knows those).
  final RestoreSummary summary;

  /// Relative paths of photos that replaced items no longer use; delete
  /// them after the commit.
  final List<String> replacedPhotoPaths;
}

/// Reads all data for a backup and writes a backup back, in SQL.
class BackupLocalDataSource {
  const BackupLocalDataSource(this._database, this._ids, this._clock);

  final AppDatabase _database;
  final IdGenerator _ids;
  final Clock _clock;

  Database get _db => _database.db;

  /// All records; item photos are app-relative paths.
  Future<BackupSnapshot> readSnapshot() => runDb(
    () => _db.transaction((txn) async {
      final categories = await txn.query(Tables.categories, orderBy: 'name');
      final locations = await txn.query(
        Tables.locations,
        orderBy: '${LocationCols.parentId} IS NOT NULL, ${Cols.createdAt}',
      );
      final items = await txn.rawQuery('''
        SELECT i.*, img.${ItemImageCols.filePath} AS photo_path
        FROM ${Tables.items} i
        LEFT JOIN ${Tables.itemImages} img
          ON img.${Cols.id} = i.${ItemCols.coverImageId}
        ORDER BY i.${Cols.createdAt}
      ''');
      final reminders = await txn.query(
        Tables.reminders,
        orderBy: Cols.createdAt,
      );
      return BackupSnapshot(
        createdAt: _clock.now(),
        schemaVersion: AppDatabase.schemaVersion,
        categories: [
          for (final r in categories)
            BackupCategory(
              id: r[Cols.id]! as String,
              name: r[Cols.name]! as String,
              icon: r[Cols.icon] as String?,
              color: r[Cols.color] as int?,
              isDefault: r[CategoryCols.isDefault] == 1,
              createdAt: r[Cols.createdAt]! as int,
              updatedAt: r[Cols.updatedAt]! as int,
            ),
        ],
        locations: [
          for (final r in locations)
            BackupLocation(
              id: r[Cols.id]! as String,
              parentId: r[LocationCols.parentId] as String?,
              name: r[Cols.name]! as String,
              createdAt: r[Cols.createdAt]! as int,
              updatedAt: r[Cols.updatedAt]! as int,
            ),
        ],
        items: [
          for (final r in items)
            BackupItem(
              id: r[Cols.id]! as String,
              name: r[Cols.name]! as String,
              description: r[Cols.description] as String?,
              quantity: r[ItemCols.quantity]! as int,
              categoryId: r[ItemCols.categoryId] as String?,
              locationId: r[ItemCols.locationId] as String?,
              isFavorite: r[ItemCols.isFavorite] == 1,
              isArchived: r[ItemCols.isArchived] == 1,
              purchaseDate: r[ItemCols.purchaseDate] as String?,
              warrantyExpiresOn: r[ItemCols.warrantyExpiresOn] as String?,
              expiresOn: r[ItemCols.expiresOn] as String?,
              photo: r['photo_path'] as String?,
              createdAt: r[Cols.createdAt]! as int,
              updatedAt: r[Cols.updatedAt]! as int,
            ),
        ],
        reminders: [
          for (final r in reminders)
            BackupReminder(
              id: r[Cols.id]! as String,
              kind: r[ReminderCols.kind]! as String,
              itemId: r[ReminderCols.itemId] as String?,
              title: r[ReminderCols.title] as String?,
              remindOn: r[ReminderCols.remindOn] as String?,
              leadDays: r[ReminderCols.leadDays]! as int,
              minuteOfDay: r[ReminderCols.minuteOfDay]! as int,
              isEnabled: r[ReminderCols.isEnabled] == 1,
              createdAt: r[Cols.createdAt]! as int,
              updatedAt: r[Cols.updatedAt]! as int,
            ),
        ],
      );
    }),
  );

  /// Which of [ids] exist in [table].
  Future<Set<String>> existingIds(String table, Iterable<String> ids) =>
      runDb(() => _existing(_db, table, ids.toList()));

  static Future<Set<String>> _existing(
    DatabaseExecutor db,
    String table,
    List<String> ids,
  ) async {
    final found = <String>{};
    // Stay well below SQLite's bound-variable limit (999 on old Android).
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, (i + 500).clamp(0, ids.length));
      final rows = await db.query(
        table,
        columns: [Cols.id],
        where: '${Cols.id} IN (${List.filled(chunk.length, '?').join(',')})',
        whereArgs: chunk,
      );
      found.addAll(rows.map((r) => r[Cols.id]! as String));
    }
    return found;
  }

  /// Writes [snapshot] in one transaction. Item photos must already be
  /// app-relative paths of copied files (or `null`).
  ///
  /// * Categories and places are matched to existing ones by id, then by
  ///   name (names are unique), and never modified; new ones are added.
  /// * Items and reminders that already exist follow [policy]. Reminders
  ///   of a kept (not replaced) item are skipped.
  /// * Reminders get fresh notification ids.
  Future<RestoreOutcome> restore(
    BackupSnapshot snapshot,
    DuplicatePolicy policy,
  ) => runDb(
    () => _db.transaction((txn) async {
      final replace = policy == DuplicatePolicy.replaceExisting;
      final categoryIds = await _restoreCategories(txn, snapshot.categories);
      final locationIds = await _restoreLocations(txn, snapshot.locations);

      final existingItems = await _existing(txn, Tables.items, [
        for (final i in snapshot.items) i.id,
      ]);
      var added = 0, replaced = 0, skipped = 0;
      final skippedItems = <String>{};
      final oldPhotos = <String>[];
      for (final item in snapshot.items) {
        final values = {
          Cols.name: item.name,
          Cols.description: item.description,
          ItemCols.quantity: item.quantity,
          ItemCols.categoryId: categoryIds[item.categoryId],
          ItemCols.locationId: locationIds[item.locationId],
          ItemCols.coverImageId: null,
          ItemCols.isFavorite: item.isFavorite ? 1 : 0,
          ItemCols.isArchived: item.isArchived ? 1 : 0,
          ItemCols.purchaseDate: item.purchaseDate,
          ItemCols.warrantyExpiresOn: item.warrantyExpiresOn,
          ItemCols.expiresOn: item.expiresOn,
          Cols.createdAt: item.createdAt,
          Cols.updatedAt: item.updatedAt,
        };
        if (!existingItems.contains(item.id)) {
          await txn.insert(Tables.items, {Cols.id: item.id, ...values});
          added++;
        } else if (replace) {
          oldPhotos.addAll(await _photoPaths(txn, item.id));
          await txn.delete(
            Tables.itemImages,
            where: '${ItemImageCols.itemId} = ?',
            whereArgs: [item.id],
          );
          await txn.update(
            Tables.items,
            values,
            where: '${Cols.id} = ?',
            whereArgs: [item.id],
          );
          replaced++;
        } else {
          skippedItems.add(item.id);
          skipped++;
          continue;
        }
        if (item.photo case final photo?) {
          await _attachPhoto(txn, item.id, photo, item.updatedAt);
        }
      }

      final (remindersAdded, remindersSkipped) = await _restoreReminders(
        txn,
        snapshot.reminders,
        skippedItems: skippedItems,
        replace: replace,
      );
      return RestoreOutcome(
        summary: RestoreSummary(
          itemsAdded: added,
          itemsReplaced: replaced,
          itemsSkipped: skipped,
          remindersAdded: remindersAdded,
          remindersSkipped: remindersSkipped,
        ),
        replacedPhotoPaths: oldPhotos,
      );
    }),
  );

  /// Backup category id → id to use here.
  Future<Map<String, String>> _restoreCategories(
    Transaction txn,
    List<BackupCategory> categories,
  ) async {
    final map = <String, String>{};
    for (final c in categories) {
      final sameId = await txn.query(
        Tables.categories,
        columns: [Cols.id],
        where: '${Cols.id} = ?',
        whereArgs: [c.id],
      );
      final rows = sameId.isNotEmpty
          ? sameId
          : await txn.query(
              Tables.categories,
              columns: [Cols.id],
              where: '${Cols.name} = ? COLLATE NOCASE',
              whereArgs: [c.name],
            );
      if (rows.isNotEmpty) {
        map[c.id] = rows.first[Cols.id]! as String;
        continue;
      }
      await txn.insert(Tables.categories, {
        Cols.id: c.id,
        Cols.name: c.name,
        Cols.icon: c.icon,
        Cols.color: c.color,
        CategoryCols.isDefault: c.isDefault ? 1 : 0,
        Cols.createdAt: c.createdAt,
        Cols.updatedAt: c.updatedAt,
      });
      map[c.id] = c.id;
    }
    return map;
  }

  /// Backup place id → id to use here. Parents are restored first.
  Future<Map<String, String>> _restoreLocations(
    Transaction txn,
    List<BackupLocation> locations,
  ) async {
    final byId = {for (final l in locations) l.id: l};
    final map = <String, String>{};

    Future<String> restoreOne(BackupLocation l) async {
      if (map[l.id] case final id?) return id;
      final parentId = switch (l.parentId) {
        // Validated: parents exist and there are no cycles.
        final id? => await restoreOne(byId[id]!),
        null => null,
      };
      final sameId = await txn.query(
        Tables.locations,
        columns: [Cols.id],
        where: '${Cols.id} = ?',
        whereArgs: [l.id],
      );
      final sameName = sameId.isNotEmpty
          ? sameId
          : await txn.query(
              Tables.locations,
              columns: [Cols.id],
              where:
                  "IFNULL(${LocationCols.parentId}, '') = ? "
                  'AND ${Cols.name} = ? COLLATE NOCASE',
              whereArgs: [parentId ?? '', l.name],
            );
      if (sameName.isNotEmpty) {
        return map[l.id] = sameName.first[Cols.id]! as String;
      }
      await txn.insert(Tables.locations, {
        Cols.id: l.id,
        LocationCols.parentId: parentId,
        Cols.name: l.name,
        Cols.createdAt: l.createdAt,
        Cols.updatedAt: l.updatedAt,
      });
      return map[l.id] = l.id;
    }

    for (final l in locations) {
      await restoreOne(l);
    }
    return map;
  }

  Future<List<String>> _photoPaths(Transaction txn, String itemId) async {
    final rows = await txn.query(
      Tables.itemImages,
      columns: [ItemImageCols.filePath],
      where: '${ItemImageCols.itemId} = ?',
      whereArgs: [itemId],
    );
    return [for (final r in rows) r[ItemImageCols.filePath]! as String];
  }

  Future<void> _attachPhoto(
    Transaction txn,
    String itemId,
    String relativePath,
    int createdAt,
  ) async {
    final imageId = _ids.newId();
    await txn.insert(Tables.itemImages, {
      Cols.id: imageId,
      ItemImageCols.itemId: itemId,
      ItemImageCols.filePath: relativePath,
      ItemImageCols.sortOrder: 0,
      Cols.createdAt: createdAt,
    });
    await txn.update(
      Tables.items,
      {ItemCols.coverImageId: imageId},
      where: '${Cols.id} = ?',
      whereArgs: [itemId],
    );
  }

  Future<(int, int)> _restoreReminders(
    Transaction txn,
    List<BackupReminder> reminders, {
    required Set<String> skippedItems,
    required bool replace,
  }) async {
    final next = await txn.rawQuery(
      'SELECT IFNULL(MAX(${ReminderCols.notificationId}), 0) + 1 AS n '
      'FROM ${Tables.reminders}',
    );
    var notificationId = next.single['n']! as int;
    final existing = await _existing(txn, Tables.reminders, [
      for (final r in reminders) r.id,
    ]);
    var added = 0, skipped = 0;
    for (final r in reminders) {
      if (r.itemId != null && skippedItems.contains(r.itemId)) {
        skipped++;
        continue;
      }
      // Another reminder of the same kind for the item (different id).
      final sameSlot = r.kind == 'custom'
          ? const <Map<String, Object?>>[]
          : await txn.query(
              Tables.reminders,
              columns: [Cols.id],
              where:
                  '${ReminderCols.itemId} = ? AND ${ReminderCols.kind} = ? '
                  'AND ${Cols.id} != ?',
              whereArgs: [r.itemId, r.kind, r.id],
            );
      if ((existing.contains(r.id) || sameSlot.isNotEmpty) && !replace) {
        skipped++;
        continue;
      }
      await txn.delete(
        Tables.reminders,
        where: '${Cols.id} = ?',
        whereArgs: [r.id],
      );
      for (final row in sameSlot) {
        await txn.delete(
          Tables.reminders,
          where: '${Cols.id} = ?',
          whereArgs: [row[Cols.id]],
        );
      }
      await txn.insert(Tables.reminders, {
        Cols.id: r.id,
        ReminderCols.notificationId: notificationId++,
        ReminderCols.kind: r.kind,
        ReminderCols.itemId: r.itemId,
        ReminderCols.title: r.kind == 'custom' ? r.title?.trim() : null,
        ReminderCols.remindOn: r.kind == 'custom' ? r.remindOn : null,
        ReminderCols.leadDays: r.kind == 'custom' ? 0 : r.leadDays,
        ReminderCols.minuteOfDay: r.minuteOfDay,
        ReminderCols.isEnabled: r.isEnabled ? 1 : 0,
        Cols.createdAt: r.createdAt,
        Cols.updatedAt: r.updatedAt,
      });
      added++;
    }
    return (added, skipped);
  }
}
