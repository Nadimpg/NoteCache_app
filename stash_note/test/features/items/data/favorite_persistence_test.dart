import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stash_note/core/database/app_database.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/features/items/data/datasources/item_local_data_source.dart';
import 'package:stash_note/features/items/data/repositories/item_repository_impl.dart';
import 'package:stash_note/features/items/domain/entities/item_input.dart';
import 'package:stash_note/features/items/domain/entities/item_query.dart';

import '../../../helpers/test_database.dart';
import '../../../helpers/test_images.dart';

/// Favorites survive closing and reopening the database file (an app
/// restart).
void main() {
  late Directory dir;
  late TestImages images;

  setUp(() async {
    sqfliteFfiInit();
    dir = await Directory.systemTemp.createTemp('stashnote_fav_');
    images = await TestImages.create();
  });
  tearDown(() async {
    await images.dispose();
    await dir.delete(recursive: true);
  });

  Future<(AppDatabase, ItemRepositoryImpl)> open() async {
    final clock = FakeClock();
    final ids = SequentialIds();
    final db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: p.join(dir.path, 'stash.db'),
      clock: clock,
      ids: ids,
    );
    return (
      db,
      ItemRepositoryImpl(
        ItemLocalDataSource(db, ids, clock, images.service.absolutePath),
        images.service,
        const LoggerService(),
      ),
    );
  }

  test('favorite flag persists across reopen', () async {
    var (db, repo) = await open();
    final id = (await repo.createItem(
      const ItemInput(name: 'Passport', roomName: 'Study'),
    )).valueOrNull!.id;
    await repo.setFavorite(id, isFavorite: true);
    await db.close();

    (db, repo) = await open();
    final favorites = (await repo.getItemSummaries(
      const ItemQuery(favoritesOnly: true),
    )).valueOrNull!;
    expect(favorites.single.id, id);
    expect(favorites.single.isFavorite, isTrue);
    expect((await repo.countItems(favoritesOnly: true)).valueOrNull, 1);

    await repo.setFavorite(id, isFavorite: false);
    await db.close();
    (db, repo) = await open();
    expect(
      (await repo.getItemSummaries(const ItemQuery(favoritesOnly: true)))
          .valueOrNull,
      isEmpty,
    );
    await db.close();
  });
}
