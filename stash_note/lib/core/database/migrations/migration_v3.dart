import 'package:sqflite/sqflite.dart';

/// Schema version 3: local reminders.
///
/// * `kind`: `warranty` / `expiry` (follow the item's date, [lead_days]
///   before it) or `custom` (own `title` and `remind_on` date).
/// * `notification_id`: stable integer id for the system notification, so
///   rescheduling replaces instead of duplicating.
/// * At most one warranty and one expiry reminder per item (partial
///   unique index; supported since SQLite 3.8).
Future<void> migrateV3(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE reminders (
      id TEXT PRIMARY KEY NOT NULL,
      notification_id INTEGER NOT NULL UNIQUE,
      kind TEXT NOT NULL CHECK (kind IN ('warranty', 'expiry', 'custom')),
      item_id TEXT REFERENCES items (id) ON DELETE CASCADE,
      title TEXT,
      remind_on TEXT,
      lead_days INTEGER NOT NULL DEFAULT 0 CHECK (lead_days >= 0),
      minute_of_day INTEGER NOT NULL DEFAULT 540
        CHECK (minute_of_day BETWEEN 0 AND 1439),
      is_enabled INTEGER NOT NULL DEFAULT 1,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      CHECK (kind = 'custom' OR item_id IS NOT NULL),
      CHECK (kind != 'custom' OR (title IS NOT NULL AND remind_on IS NOT NULL))
    )
  ''');
  await db.execute('CREATE INDEX idx_reminders_item ON reminders (item_id)');
  await db.execute(
    "CREATE UNIQUE INDEX idx_reminders_item_kind ON reminders (item_id, kind) "
    "WHERE kind != 'custom'",
  );
}
