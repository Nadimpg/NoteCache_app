import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/db_errors.dart';
import '../../../../core/database/tables.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/calendar_date.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/item_input.dart';
import '../../domain/entities/item_query.dart';
import '../../domain/entities/item_summary.dart';
import '../../domain/entities/photo_change.dart';
import '../models/item_model.dart';

/// Database access for items. Photo *files* are handled by the repository;
/// this class only stores and returns their relative paths.
class ItemLocalDataSource {
  const ItemLocalDataSource(
    this._database,
    this._ids,
    this._clock,
    this._resolvePhoto,
  );

  final AppDatabase _database;
  final IdGenerator _ids;
  final Clock _clock;

  /// Turns a stored relative photo path into an absolute file path.
  final String Function(String relative) _resolvePhoto;

  Database get _db => _database.db;

  Future<Item> getItem(String id) => runDb(() => _getItem(_db, id));

  Future<Item> _getItem(DatabaseExecutor db, String id) async {
    final rows = await db.rawQuery(
      'SELECT i.*, ${ItemModel.joinColumns} '
      'FROM ${Tables.items} i ${ItemModel.joins} '
      'WHERE i.id = ? LIMIT 1',
      [id],
    );
    if (rows.isEmpty) throw RecordNotFoundException('Item $id not found');
    return ItemModel.fromMap(rows.first, _resolvePhoto);
  }

  /// Inserts the item, its location (created if new), its photo row
  /// ([photoRelativePath], already stored on disk) and a "created" event,
  /// all in one transaction.
  Future<Item> createItem(ItemInput input, {String? photoRelativePath}) =>
      runDb(() {
        return _db.transaction((txn) async {
          final id = _ids.newId();
          final now = _clock.now().millisecondsSinceEpoch;
          final locationId = await _resolveLocation(txn, input, now);
          await txn.insert(Tables.items, {
            Cols.id: id,
            ..._fields(input),
            ItemCols.locationId: locationId,
            Cols.createdAt: now,
            Cols.updatedAt: now,
          });
          if (photoRelativePath != null) {
            await _attachPhoto(txn, id, photoRelativePath, now);
          }
          await _insertEvent(txn, id, 'created', now, to: locationId);
          return _getItem(txn, id);
        });
      });

  /// Updates the item and applies [ItemInput.photo]. Returns the updated
  /// item and the relative paths of photo files that are no longer used
  /// (delete them after this succeeds).
  Future<({Item item, List<String> replacedPhotos})> updateItem(
    String id,
    ItemInput input, {
    String? photoRelativePath,
  }) => runDb(() {
    return _db.transaction((txn) async {
      final now = _clock.now().millisecondsSinceEpoch;
      final current = await txn.query(
        Tables.items,
        columns: [ItemCols.locationId],
        where: '${Cols.id} = ?',
        whereArgs: [id],
      );
      if (current.isEmpty) throw RecordNotFoundException('Item $id not found');
      final oldLocationId = current.first[ItemCols.locationId] as String?;
      final locationId = await _resolveLocation(txn, input, now);

      await txn.update(
        Tables.items,
        {
          ..._fields(input),
          ItemCols.locationId: locationId,
          Cols.updatedAt: now,
        },
        where: '${Cols.id} = ?',
        whereArgs: [id],
      );

      final replaced = <String>[];
      if (input.photo is! KeepPhoto) {
        replaced.addAll(await _detachPhotos(txn, id));
        if (photoRelativePath != null) {
          await _attachPhoto(txn, id, photoRelativePath, now);
        }
      }

      if (oldLocationId != locationId) {
        await _insertEvent(
          txn,
          id,
          'moved',
          now,
          from: oldLocationId,
          to: locationId,
        );
      } else {
        await _insertEvent(txn, id, 'edited', now);
      }
      return (item: await _getItem(txn, id), replacedPhotos: replaced);
    });
  });

  /// Deletes the item (history and photo rows cascade). Returns the
  /// relative paths of its photo files.
  Future<List<String>> deleteItem(String id) => runDb(() {
    return _db.transaction((txn) async {
      final photos = await _photoPaths(txn, id);
      final count = await txn.delete(
        Tables.items,
        where: '${Cols.id} = ?',
        whereArgs: [id],
      );
      if (count == 0) throw RecordNotFoundException('Item $id not found');
      return photos;
    });
  });

  Future<void> setFavorite(String id, {required bool isFavorite}) =>
      runDb(() async {
        final count = await _db.update(
          Tables.items,
          {
            ItemCols.isFavorite: isFavorite ? 1 : 0,
            Cols.updatedAt: _clock.now().millisecondsSinceEpoch,
          },
          where: '${Cols.id} = ?',
          whereArgs: [id],
        );
        if (count == 0) throw RecordNotFoundException('Item $id not found');
      });

  Future<List<ItemSummary>> getItemSummaries(ItemQuery query) =>
      runDb(() async {
        final where = <String>['i.is_archived = 0'];
        final args = <Object?>[];
        if (query.favoritesOnly) where.add('i.is_favorite = 1');
        switch (query.category) {
          case InCategory(:final id):
            where.add('i.category_id = ?');
            args.add(id);
          case NoCategory():
            where.add('i.category_id IS NULL');
          case AnyCategory():
            break;
        }
        if (query.roomId case final roomId?) {
          // The room itself or one of its storage spots.
          where.add('(i.location_id = ? OR loc.parent_id = ?)');
          args.addAll([roomId, roomId]);
        }
        final search = query.searchText?.trim() ?? '';
        if (search.isNotEmpty) {
          final pattern = '%${_escapeLike(search)}%';
          // Name, notes, room or storage spot.
          where.add(
            r"(i.name LIKE ? ESCAPE '\' OR i.description LIKE ? ESCAPE '\' "
            r"OR loc.name LIKE ? ESCAPE '\' OR par.name LIKE ? ESCAPE '\')",
          );
          args.addAll([pattern, pattern, pattern, pattern]);
        }
        final orderBy = switch (query.sort) {
          ItemSort.newestFirst => 'i.created_at DESC, i.name COLLATE NOCASE',
          ItemSort.nameAscending => 'i.name COLLATE NOCASE, i.created_at DESC',
        };
        if (query.limit != null) args.add(query.limit);

        final rows = await _db.rawQuery('''
          SELECT i.id, i.name, i.quantity, i.is_favorite, i.created_at,
                 c.name AS category_name, c.icon AS category_icon,
                 ${ItemModel.joinColumns}
          FROM ${Tables.items} i
          LEFT JOIN ${Tables.categories} c ON c.id = i.category_id
          ${ItemModel.joins}
          WHERE ${where.join(' AND ')}
          ORDER BY $orderBy
          ${query.limit != null ? 'LIMIT ?' : ''}
        ''', args);
        return [
          for (final row in rows) ItemModel.summaryFromMap(row, _resolvePhoto),
        ];
      });

  Future<int> countItems({bool favoritesOnly = false}) => runDb(() async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS n FROM ${Tables.items} WHERE is_archived = 0'
      '${favoritesOnly ? ' AND is_favorite = 1' : ''}',
    );
    return rows.first['n']! as int;
  });

  /// Relative paths of every stored photo that an item references.
  Future<Set<String>> referencedPhotoPaths() => runDb(() async {
    final rows = await _db.query(
      Tables.itemImages,
      columns: [ItemImageCols.filePath],
    );
    return {for (final r in rows) r[ItemImageCols.filePath]! as String};
  });

  Map<String, Object?> _fields(ItemInput input) => {
    Cols.name: input.name,
    Cols.description: input.description,
    ItemCols.quantity: input.quantity,
    ItemCols.categoryId: input.categoryId,
    ItemCols.isFavorite: input.isFavorite ? 1 : 0,
    ItemCols.purchaseDate: CalendarDate.toDb(input.purchaseDate),
    ItemCols.warrantyExpiresOn: CalendarDate.toDb(input.warrantyExpiresOn),
    ItemCols.expiresOn: CalendarDate.toDb(input.expiresOn),
  };

  /// Room → storage spot, creating either when new. Returns the most
  /// specific location id, or `null` when no room is given.
  Future<String?> _resolveLocation(
    DatabaseExecutor txn,
    ItemInput input,
    int now,
  ) async {
    final room = input.roomName;
    if (room == null) return null;
    final roomId = await _findOrCreateLocation(txn, room, null, now);
    final spot = input.storageName;
    if (spot == null) return roomId;
    return _findOrCreateLocation(txn, spot, roomId, now);
  }

  Future<String> _findOrCreateLocation(
    DatabaseExecutor txn,
    String name,
    String? parentId,
    int now,
  ) async {
    final rows = await txn.rawQuery(
      'SELECT ${Cols.id} FROM ${Tables.locations} '
      "WHERE IFNULL(${LocationCols.parentId}, '') = IFNULL(?, '') "
      'AND ${Cols.name} = ? COLLATE NOCASE LIMIT 1',
      [parentId, name],
    );
    if (rows.isNotEmpty) return rows.first[Cols.id]! as String;
    final id = _ids.newId();
    await txn.insert(Tables.locations, {
      Cols.id: id,
      LocationCols.parentId: parentId,
      Cols.name: name,
      Cols.createdAt: now,
      Cols.updatedAt: now,
    });
    return id;
  }

  Future<void> _attachPhoto(
    DatabaseExecutor txn,
    String itemId,
    String relativePath,
    int now,
  ) async {
    final imageId = _ids.newId();
    await txn.insert(Tables.itemImages, {
      Cols.id: imageId,
      ItemImageCols.itemId: itemId,
      ItemImageCols.filePath: relativePath,
      ItemImageCols.sortOrder: 0,
      Cols.createdAt: now,
    });
    await txn.update(
      Tables.items,
      {ItemCols.coverImageId: imageId},
      where: '${Cols.id} = ?',
      whereArgs: [itemId],
    );
  }

  /// Removes all photo rows of an item; returns their file paths.
  Future<List<String>> _detachPhotos(
    DatabaseExecutor txn,
    String itemId,
  ) async {
    final paths = await _photoPaths(txn, itemId);
    await txn.delete(
      Tables.itemImages,
      where: '${ItemImageCols.itemId} = ?',
      whereArgs: [itemId],
    );
    await txn.update(
      Tables.items,
      {ItemCols.coverImageId: null},
      where: '${Cols.id} = ?',
      whereArgs: [itemId],
    );
    return paths;
  }

  Future<List<String>> _photoPaths(DatabaseExecutor txn, String itemId) async {
    final rows = await txn.query(
      Tables.itemImages,
      columns: [ItemImageCols.filePath],
      where: '${ItemImageCols.itemId} = ?',
      whereArgs: [itemId],
    );
    return [for (final r in rows) r[ItemImageCols.filePath]! as String];
  }

  Future<void> _insertEvent(
    DatabaseExecutor txn,
    String itemId,
    String type,
    int now, {
    String? from,
    String? to,
  }) => txn.insert(Tables.itemEvents, {
    Cols.id: _ids.newId(),
    ItemEventCols.itemId: itemId,
    ItemEventCols.type: type,
    ItemEventCols.fromLocationId: from,
    ItemEventCols.toLocationId: to,
    Cols.createdAt: now,
  });

  /// Escapes LIKE wildcards so user text is matched literally.
  static String _escapeLike(String text) => text
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');
}
