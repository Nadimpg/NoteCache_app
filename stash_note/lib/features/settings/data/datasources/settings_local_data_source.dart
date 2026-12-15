import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/db_errors.dart';
import '../../../../core/database/tables.dart';

/// Key/value access to the `settings` table.
class SettingsLocalDataSource {
  const SettingsLocalDataSource(this._database);

  final AppDatabase _database;

  static const themeModeKey = 'theme_mode';

  Future<String?> read(String key) => runDb(() async {
    final rows = await _database.db.query(
      Tables.settings,
      columns: [SettingsCols.value],
      where: '${SettingsCols.key} = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first[SettingsCols.value] as String?;
  });

  Future<void> write(String key, String value) => runDb(
    () => _database.db.insert(Tables.settings, {
      SettingsCols.key: key,
      SettingsCols.value: value,
    }, conflictAlgorithm: ConflictAlgorithm.replace),
  );
}
