import 'package:sqflite/sqflite.dart';

/// Schema version 2: purchase, warranty and expiry dates on items.
///
/// Calendar dates are stored as ISO `YYYY-MM-DD` TEXT (not timestamps) so
/// they never shift with time zones.
Future<void> migrateV2(DatabaseExecutor db) async {
  await db.execute('ALTER TABLE items ADD COLUMN purchase_date TEXT');
  await db.execute('ALTER TABLE items ADD COLUMN warranty_expires_on TEXT');
  await db.execute('ALTER TABLE items ADD COLUMN expires_on TEXT');
  await db.execute('CREATE INDEX idx_items_expires ON items (expires_on)');
  await db.execute(
    'CREATE INDEX idx_items_warranty ON items (warranty_expires_on)',
  );
}
