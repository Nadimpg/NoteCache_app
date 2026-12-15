import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../utils/clock.dart';
import '../utils/id_generator.dart';
import 'migrations/migration_v1.dart';
import 'migrations/migration_v2.dart';
import 'migrations/migration_v3.dart';

/// The app's single SQLite connection. Nothing else opens the database.
class AppDatabase {
  AppDatabase._(this.db);

  /// Current schema version. Bump it and add a migration in [_migrations]
  /// for every schema change.
  static const int schemaVersion = 3;

  static const String fileName = 'stashnote.db';

  final Database db;

  /// Opens (creating or migrating as needed) the database.
  ///
  /// Tests pass `databaseFactoryFfi` and `inMemoryDatabasePath`.
  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
    IdGenerator ids = const IdGenerator(),
    Clock clock = const Clock(),
    @visibleForTesting int version = schemaVersion,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), fileName);
    final isMemory = dbPath == inMemoryDatabasePath;

    Future<void> runMigrations(Database db, int from, int to) async {
      for (var version = from + 1; version <= to; version++) {
        final migration = _migrations[version];
        if (migration == null) {
          throw StateError('Missing migration for schema version $version');
        }
        await migration(db, ids, clock);
      }
    }

    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: version,
        singleInstance: !isMemory,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          if (!isMemory) {
            // rawQuery: this PRAGMA returns a row, which execute() rejects
            // on Android.
            await db.rawQuery('PRAGMA journal_mode = WAL');
          }
        },
        // sqflite runs onCreate/onUpgrade inside a transaction.
        onCreate: (db, version) => runMigrations(db, 0, version),
        onUpgrade: runMigrations,
      ),
    );
    return AppDatabase._(db);
  }

  static final Map<
    int,
    Future<void> Function(DatabaseExecutor db, IdGenerator ids, Clock clock)
  >
  _migrations = {
    1: (db, ids, clock) => migrateV1(db, ids: ids, clock: clock),
    2: (db, ids, clock) => migrateV2(db),
    3: (db, ids, clock) => migrateV3(db),
  };

  Future<void> close() => db.close();
}
