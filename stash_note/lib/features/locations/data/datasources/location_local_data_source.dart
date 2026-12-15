import '../../../../core/database/app_database.dart';
import '../../../../core/database/db_errors.dart';
import '../../../../core/database/tables.dart';
import '../../domain/entities/room.dart';

class LocationLocalDataSource {
  const LocationLocalDataSource(this._database);

  final AppDatabase _database;

  Future<List<Room>> getRooms() => runDb(() async {
    final rows = await _database.db.rawQuery('''
      SELECT r.id AS room_id, r.name AS room_name, s.name AS spot_name
      FROM ${Tables.locations} r
      LEFT JOIN ${Tables.locations} s ON s.parent_id = r.id
      WHERE r.parent_id IS NULL
      ORDER BY r.name COLLATE NOCASE, s.name COLLATE NOCASE
    ''');
    final rooms = <String, ({String name, List<String> spots})>{};
    for (final row in rows) {
      final id = row['room_id']! as String;
      final entry = rooms.putIfAbsent(
        id,
        () => (name: row['room_name']! as String, spots: <String>[]),
      );
      if (row['spot_name'] case final String spot) entry.spots.add(spot);
    }
    return [
      for (final MapEntry(key: id, value: r) in rooms.entries)
        Room(id: id, name: r.name, storageSpots: List.unmodifiable(r.spots)),
    ];
  });
}
