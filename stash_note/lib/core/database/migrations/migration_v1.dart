import 'package:sqflite/sqflite.dart';

import '../../utils/clock.dart';
import '../../utils/id_generator.dart';

/// Schema version 1. Never edit this once a release has shipped — add a
/// new migration instead.
///
/// Note: full-text search (FTS5) is intentionally not used: many Android
/// system SQLite builds do not include the FTS5 module.
Future<void> migrateV1(
  DatabaseExecutor db, {
  required IdGenerator ids,
  required Clock clock,
}) async {
  const statements = [
    '''
    CREATE TABLE locations (
      id TEXT PRIMARY KEY NOT NULL,
      parent_id TEXT REFERENCES locations(id) ON DELETE RESTRICT,
      name TEXT NOT NULL CHECK (length(trim(name)) > 0),
      description TEXT,
      icon TEXT,
      color INTEGER,
      image_path TEXT,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )''',
    // Expression index so names are unique among siblings, including at
    // the root (where parent_id is NULL).
    'CREATE UNIQUE INDEX idx_locations_parent_name '
        "ON locations (IFNULL(parent_id, ''), name COLLATE NOCASE)",
    '''
    CREATE TABLE categories (
      id TEXT PRIMARY KEY NOT NULL,
      name TEXT NOT NULL CHECK (length(trim(name)) > 0),
      icon TEXT,
      color INTEGER,
      is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )''',
    'CREATE UNIQUE INDEX idx_categories_name '
        'ON categories (name COLLATE NOCASE)',
    '''
    CREATE TABLE items (
      id TEXT PRIMARY KEY NOT NULL,
      name TEXT NOT NULL CHECK (length(trim(name)) > 0),
      description TEXT,
      quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity >= 0),
      location_id TEXT REFERENCES locations(id) ON DELETE RESTRICT,
      category_id TEXT REFERENCES categories(id) ON DELETE SET NULL,
      cover_image_id TEXT,
      is_favorite INTEGER NOT NULL DEFAULT 0 CHECK (is_favorite IN (0, 1)),
      is_archived INTEGER NOT NULL DEFAULT 0 CHECK (is_archived IN (0, 1)),
      last_seen_at INTEGER,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_items_location ON items (location_id)',
    'CREATE INDEX idx_items_category ON items (category_id)',
    'CREATE INDEX idx_items_favorite ON items (is_favorite)',
    'CREATE INDEX idx_items_created ON items (created_at)',
    'CREATE INDEX idx_items_updated ON items (updated_at)',
    '''
    CREATE TABLE item_images (
      id TEXT PRIMARY KEY NOT NULL,
      item_id TEXT NOT NULL REFERENCES items(id) ON DELETE CASCADE,
      file_path TEXT NOT NULL,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_item_images_item ON item_images (item_id)',
    '''
    CREATE TABLE tags (
      id TEXT PRIMARY KEY NOT NULL,
      name TEXT NOT NULL CHECK (length(trim(name)) > 0),
      created_at INTEGER NOT NULL
    )''',
    'CREATE UNIQUE INDEX idx_tags_name ON tags (name COLLATE NOCASE)',
    '''
    CREATE TABLE item_tags (
      item_id TEXT NOT NULL REFERENCES items(id) ON DELETE CASCADE,
      tag_id TEXT NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
      PRIMARY KEY (item_id, tag_id)
    )''',
    'CREATE INDEX idx_item_tags_tag ON item_tags (tag_id)',
    '''
    CREATE TABLE item_events (
      id TEXT PRIMARY KEY NOT NULL,
      item_id TEXT NOT NULL REFERENCES items(id) ON DELETE CASCADE,
      type TEXT NOT NULL CHECK (type IN ('created', 'moved', 'edited')),
      from_location_id TEXT,
      to_location_id TEXT,
      note TEXT,
      created_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_item_events_item ON item_events (item_id, created_at)',
    '''
    CREATE TABLE settings (
      key TEXT PRIMARY KEY NOT NULL,
      value TEXT
    )''',
  ];

  for (final sql in statements) {
    await db.execute(sql);
  }

  // Starter categories so the app is useful from the first launch.
  const defaults = [
    ('Documents', 'documents'),
    ('Electronics', 'electronics'),
    ('Tools', 'tools'),
    ('Clothing', 'clothing'),
    ('Kitchen', 'kitchen'),
    ('Personal', 'personal'),
    ('Other', 'other'),
  ];
  final now = clock.now().millisecondsSinceEpoch;
  for (final (name, icon) in defaults) {
    await db.insert('categories', {
      'id': ids.newId(),
      'name': name,
      'icon': icon,
      'is_default': 1,
      'created_at': now,
      'updated_at': now,
    });
  }
}
