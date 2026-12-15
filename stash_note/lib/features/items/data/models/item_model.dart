import '../../../../core/database/tables.dart';
import '../../../../core/utils/calendar_date.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/item_summary.dart';

/// Row ⇄ entity mapping. Rows come from queries that join the item's
/// cover photo (`photo_path`) and its location with its parent
/// (`loc_name`, `parent_name`).
abstract final class ItemModel {
  /// SELECT list fragment shared by item and summary queries.
  static const joinColumns = '''
    img.file_path AS photo_path,
    loc.name AS loc_name,
    par.name AS parent_name''';

  /// FROM fragment matching [joinColumns]; items are aliased `i`.
  static const joins =
      '''
    LEFT JOIN ${Tables.itemImages} img ON img.id = i.cover_image_id
    LEFT JOIN ${Tables.locations} loc ON loc.id = i.location_id
    LEFT JOIN ${Tables.locations} par ON par.id = loc.parent_id''';

  static Item fromMap(
    Map<String, Object?> map,
    String Function(String relative) resolvePhoto,
  ) {
    final (room, storage) = _location(map);
    return Item(
      id: map[Cols.id]! as String,
      name: map[Cols.name]! as String,
      description: map[Cols.description] as String?,
      quantity: map[ItemCols.quantity]! as int,
      categoryId: map[ItemCols.categoryId] as String?,
      locationId: map[ItemCols.locationId] as String?,
      roomName: room,
      storageName: storage,
      photoPath: _photo(map, resolvePhoto),
      isFavorite: map[ItemCols.isFavorite] == 1,
      purchaseDate: CalendarDate.fromDb(map[ItemCols.purchaseDate]),
      warrantyExpiresOn: CalendarDate.fromDb(map[ItemCols.warrantyExpiresOn]),
      expiresOn: CalendarDate.fromDb(map[ItemCols.expiresOn]),
      createdAt: _date(map[Cols.createdAt]),
      updatedAt: _date(map[Cols.updatedAt]),
    );
  }

  static ItemSummary summaryFromMap(
    Map<String, Object?> map,
    String Function(String relative) resolvePhoto,
  ) {
    final (room, storage) = _location(map);
    return ItemSummary(
      id: map[Cols.id]! as String,
      name: map[Cols.name]! as String,
      quantity: map[ItemCols.quantity]! as int,
      isFavorite: map[ItemCols.isFavorite] == 1,
      createdAt: _date(map[Cols.createdAt]),
      categoryName: map['category_name'] as String?,
      categoryIconKey: map['category_icon'] as String?,
      roomName: room,
      storageName: storage,
      photoPath: _photo(map, resolvePhoto),
    );
  }

  /// Items point at their most specific location: a storage spot (whose
  /// parent is the room) or the room itself.
  static (String?, String?) _location(Map<String, Object?> map) {
    final loc = map['loc_name'] as String?;
    final parent = map['parent_name'] as String?;
    return parent == null ? (loc, null) : (parent, loc);
  }

  static String? _photo(
    Map<String, Object?> map,
    String Function(String) resolve,
  ) => switch (map['photo_path']) {
    final String relative => resolve(relative),
    _ => null,
  };

  static DateTime _date(Object? millis) =>
      DateTime.fromMillisecondsSinceEpoch(millis! as int);
}
