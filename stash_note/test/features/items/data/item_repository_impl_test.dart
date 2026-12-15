import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/core/database/app_database.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/features/items/data/datasources/item_local_data_source.dart';
import 'package:stash_note/features/items/data/repositories/item_repository_impl.dart';
import 'package:stash_note/features/items/domain/entities/item_input.dart';
import 'package:stash_note/features/items/domain/entities/item_query.dart';
import 'package:stash_note/features/items/domain/entities/photo_change.dart';

import '../../../helpers/test_database.dart';
import '../../../helpers/test_images.dart';

void main() {
  late AppDatabase database;
  late FakeClock clock;
  late ItemRepositoryImpl repo;
  late String toolsId;
  late TestImages images;

  setUp(() async {
    clock = FakeClock();
    final ids = SequentialIds();
    database = await openTestDatabase(clock: clock, ids: ids);
    images = await TestImages.create();
    repo = ItemRepositoryImpl(
      ItemLocalDataSource(database, ids, clock, images.service.absolutePath),
      images.service,
      const LoggerService(),
    );
    toolsId =
        (await database.db.query(
              'categories',
              where: 'name = ?',
              whereArgs: ['Tools'],
            )).first['id']!
            as String;
  });
  tearDown(() async {
    await database.close();
    await images.dispose();
  });

  Future<String> add(
    String name, {
    bool fav = false,
    String? desc,
    String? category,
    String? room,
    String? storage,
  }) async {
    clock.advance();
    final result = await repo.createItem(
      ItemInput(
        name: name,
        isFavorite: fav,
        description: desc,
        categoryId: category,
        roomName: room,
        storageName: storage,
      ),
    );
    return result.valueOrNull!.id;
  }

  test('create then get returns the stored item with timestamps', () async {
    final id = await add('Drill', category: toolsId, desc: 'Cordless');
    final item = (await repo.getItem(id)).valueOrNull!;
    expect(item.name, 'Drill');
    expect(item.description, 'Cordless');
    expect(item.categoryId, toolsId);
    expect(item.quantity, 1);
    expect(item.createdAt, clock.now());
    expect(item.updatedAt, clock.now());
  });

  test('create records a "created" history event', () async {
    final id = await add('Drill');
    final events = await database.db.query(
      'item_events',
      where: 'item_id = ?',
      whereArgs: [id],
    );
    expect(events.single['type'], 'created');
  });

  test('unknown category is a ConflictFailure, nothing saved', () async {
    final result = await repo.createItem(
      const ItemInput(name: 'Drill', categoryId: 'nope'),
    );
    expect(result.failureOrNull, isA<ConflictFailure>());
    expect((await repo.countItems()).valueOrNull, 0);
  });

  test('missing item is a NotFoundFailure', () async {
    expect((await repo.getItem('nope')).failureOrNull, isA<NotFoundFailure>());
    expect(
      (await repo.updateItem('nope', const ItemInput(name: 'x'))).failureOrNull,
      isA<NotFoundFailure>(),
    );
    expect(
      (await repo.setFavorite('nope', isFavorite: true)).failureOrNull,
      isA<NotFoundFailure>(),
    );
  });

  test('update changes fields, bumps updatedAt, logs "edited"', () async {
    final id = await add('Drill');
    final created = (await repo.getItem(id)).valueOrNull!;
    clock.advance();
    final updated = (await repo.updateItem(
      id,
      ItemInput(name: 'Impact drill', quantity: 2, categoryId: toolsId),
    )).valueOrNull!;
    expect(updated.name, 'Impact drill');
    expect(updated.quantity, 2);
    expect(updated.createdAt, created.createdAt);
    expect(updated.updatedAt.isAfter(created.updatedAt), isTrue);
    final types = (await database.db.query(
      'item_events',
      orderBy: 'created_at',
    )).map((e) => e['type']);
    expect(types, ['created', 'edited']);
  });

  test('summaries: newest first, favorites filter, limit, category', () async {
    await add('A', category: toolsId);
    await add('B', fav: true);
    await add('C', fav: true);

    final recent = (await repo.getItemSummaries(const ItemQuery(limit: 2)))
        .valueOrNull!;
    expect(recent.map((s) => s.name), ['C', 'B']);

    final favs = (await repo.getItemSummaries(
      const ItemQuery(favoritesOnly: true, sort: ItemSort.nameAscending),
    )).valueOrNull!;
    expect(favs.map((s) => s.name), ['B', 'C']);

    final all = (await repo.getItemSummaries(
      const ItemQuery(sort: ItemSort.nameAscending),
    )).valueOrNull!;
    expect(all.first.categoryName, 'Tools');
    expect(all.first.categoryIconKey, 'tools');
    expect(all[1].categoryName, isNull);
  });

  test('search matches name or notes, case-insensitive, literal', () async {
    await add('Passport', desc: 'In the blue folder');
    await add('Spare keys');
    await add('100% wool scarf');
    await add('Router_cable');

    Future<List<String>> search(String text) async =>
        (await repo.getItemSummaries(ItemQuery(searchText: text))).valueOrNull!
            .map((s) => s.name)
            .toList();

    expect(await search('pass'), ['Passport']);
    expect(await search('BLUE'), ['Passport']);
    expect(await search('%'), ['100% wool scarf']);
    expect(await search('_'), ['Router_cable']);
    expect(await search('   '), hasLength(4));
    expect(await search('zzz'), isEmpty);
  });

  test('count excludes archived items', () async {
    final id = await add('A');
    await add('B');
    await database.db.update(
      'items',
      {'is_archived': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
    expect((await repo.countItems()).valueOrNull, 1);
    await repo.setFavorite(
      (await repo.getItemSummaries(const ItemQuery())).valueOrNull!.single.id,
      isFavorite: true,
    );
    expect((await repo.countItems(favoritesOnly: true)).valueOrNull, 1);
  });

  test('changes stream fires on successful writes only', () async {
    var events = 0;
    final sub = repo.changes.listen((_) => events++);
    final id = await add('A');
    await repo.setFavorite(id, isFavorite: true);
    await repo.createItem(const ItemInput(name: 'x', categoryId: 'bad'));
    await Future<void>.delayed(Duration.zero);
    expect(events, 2);
    await sub.cancel();
  });

  test('result types', () async {
    final result = await repo.countItems();
    expect(result, isA<Success<int>>());
  });

  group('rooms and storage locations', () {
    test(
      'creates room and storage spot, reuses them case-insensitively',
      () async {
        final a = await add('Drill', room: 'Garage', storage: 'Shelf');
        final b = await add('Saw', room: 'garage', storage: 'SHELF');
        await add('Tape', room: 'Garage');

        final locations = await database.db.query('locations');
        expect(locations, hasLength(2));
        final itemA = (await repo.getItem(a)).valueOrNull!;
        final itemB = (await repo.getItem(b)).valueOrNull!;
        expect(itemA.roomName, 'Garage');
        expect(itemA.storageName, 'Shelf');
        expect(itemB.locationId, itemA.locationId);

        final summaries = (await repo.getItemSummaries(
          const ItemQuery(sort: ItemSort.nameAscending),
        )).valueOrNull!;
        expect(summaries.map((s) => s.locationPath), [
          'Garage › Shelf',
          'Garage › Shelf',
          'Garage',
        ]);
      },
    );

    test('same storage name in different rooms are different spots', () async {
      final a = await add('A', room: 'Kitchen', storage: 'Drawer');
      final b = await add('B', room: 'Office', storage: 'Drawer');
      final itemA = (await repo.getItem(a)).valueOrNull!;
      final itemB = (await repo.getItem(b)).valueOrNull!;
      expect(itemA.locationId, isNot(itemB.locationId));
      expect(await database.db.query('locations'), hasLength(4));
    });

    test('changing the location logs "moved"', () async {
      final id = await add('Drill', room: 'Garage');
      clock.advance();
      await repo.updateItem(
        id,
        const ItemInput(name: 'Drill', roomName: 'Shed', storageName: 'Box'),
      );
      final item = (await repo.getItem(id)).valueOrNull!;
      expect(item.roomName, 'Shed');
      expect(item.storageName, 'Box');
      final types = (await database.db.query(
        'item_events',
        orderBy: 'created_at',
      )).map((e) => e['type']);
      expect(types, ['created', 'moved']);
    });

    test('search matches room and storage names', () async {
      await add('Passport', room: 'Study', storage: 'Blue box');
      await add('Drill', room: 'Garage');
      Future<List<String>> search(String text) async =>
          (await repo.getItemSummaries(ItemQuery(searchText: text)))
              .valueOrNull!
              .map((s) => s.name)
              .toList();
      expect(await search('study'), ['Passport']);
      expect(await search('blue'), ['Passport']);
      expect(await search('gar'), ['Drill']);
    });
  });

  test(
    'purchase, warranty and expiry dates round-trip as calendar dates',
    () async {
      final created = (await repo.createItem(
        ItemInput(
          name: 'Fridge',
          roomName: 'Kitchen',
          purchaseDate: DateTime(2025, 2, 28),
          warrantyExpiresOn: DateTime(2027, 2, 28),
          expiresOn: DateTime(2030, 12, 31),
        ),
      )).valueOrNull!;
      final item = (await repo.getItem(created.id)).valueOrNull!;
      expect(item.purchaseDate, DateTime(2025, 2, 28));
      expect(item.warrantyExpiresOn, DateTime(2027, 2, 28));
      expect(item.expiresOn, DateTime(2030, 12, 31));
      final row = (await database.db.query('items')).single;
      expect(row['purchase_date'], '2025-02-28');

      final cleared = (await repo.updateItem(
        item.id,
        const ItemInput(name: 'Fridge', roomName: 'Kitchen'),
      )).valueOrNull!;
      expect(cleared.purchaseDate, isNull);
      expect(cleared.warrantyExpiresOn, isNull);
      expect(cleared.expiresOn, isNull);
    },
  );

  group('photos', () {
    Future<String> addWithPhoto() async {
      final source = await images.pickedPhoto();
      final result = await repo.createItem(
        ItemInput(name: 'Camera', photo: ReplacePhoto(source)),
      );
      return result.valueOrNull!.id;
    }

    test('create copies the photo into app storage', () async {
      final id = await addWithPhoto();
      final item = (await repo.getItem(id)).valueOrNull!;
      final stored = await images.storedPhotos();
      expect(stored, hasLength(1));
      expect(item.photoPath, images.service.absolutePath(stored.single));
      expect(File(item.photoPath!).existsSync(), isTrue);
      final row = (await database.db.query('item_images')).single;
      expect(row['file_path'], stored.single, reason: 'DB keeps relative');
      final summary = (await repo.getItemSummaries(const ItemQuery()))
          .valueOrNull!
          .single;
      expect(summary.photoPath, item.photoPath);
    });

    test('keeping the photo leaves the file alone', () async {
      final id = await addWithPhoto();
      final before = await images.storedPhotos();
      await repo.updateItem(id, const ItemInput(name: 'Renamed'));
      expect(await images.storedPhotos(), before);
      expect((await repo.getItem(id)).valueOrNull!.photoPath, isNotNull);
    });

    test('replacing deletes the old file after saving the new one', () async {
      final id = await addWithPhoto();
      final old = (await images.storedPhotos()).single;
      final source = await images.pickedPhoto('second.png');
      final updated = (await repo.updateItem(
        id,
        ItemInput(name: 'Camera', photo: ReplacePhoto(source)),
      )).valueOrNull!;
      final stored = await images.storedPhotos();
      expect(stored, hasLength(1));
      expect(stored.single, isNot(old));
      expect(stored.single, endsWith('.png'));
      expect(updated.photoPath, images.service.absolutePath(stored.single));
      expect(await database.db.query('item_images'), hasLength(1));
    });

    test('removing deletes the file and the row', () async {
      final id = await addWithPhoto();
      final updated = (await repo.updateItem(
        id,
        const ItemInput(name: 'Camera', photo: RemovePhoto()),
      )).valueOrNull!;
      expect(updated.photoPath, isNull);
      expect(await images.storedPhotos(), isEmpty);
      expect(await database.db.query('item_images'), isEmpty);
    });

    test('a failed save removes the newly copied photo', () async {
      final source = await images.pickedPhoto();
      final result = await repo.createItem(
        ItemInput(
          name: 'Camera',
          categoryId: 'nope',
          photo: ReplacePhoto(source),
        ),
      );
      expect(result.failureOrNull, isA<ConflictFailure>());
      expect(await images.storedPhotos(), isEmpty);
      expect((await repo.countItems()).valueOrNull, 0);
    });

    test('a failed update keeps the old photo', () async {
      final id = await addWithPhoto();
      final old = await images.storedPhotos();
      final source = await images.pickedPhoto('second.jpg');
      final result = await repo.updateItem(
        id,
        ItemInput(
          name: 'Camera',
          categoryId: 'nope',
          photo: ReplacePhoto(source),
        ),
      );
      expect(result.failureOrNull, isA<ConflictFailure>());
      expect(await images.storedPhotos(), old);
      expect((await repo.getItem(id)).valueOrNull!.photoPath, isNotNull);
    });

    test('a missing source file is a StorageFailure, nothing saved', () async {
      final result = await repo.createItem(
        ItemInput(
          name: 'Camera',
          photo: ReplacePhoto('${images.root.path}/does-not-exist.jpg'),
        ),
      );
      expect(result.failureOrNull, isA<StorageFailure>());
      expect((await repo.countItems()).valueOrNull, 0);
    });

    test('orphan clean-up deletes only unreferenced, old files', () async {
      await addWithPhoto();
      final kept = (await images.storedPhotos()).single;
      final orphan = await images.service.saveItemPhoto(
        await images.pickedPhoto('orphan.jpg'),
      );
      final fresh = await images.service.saveItemPhoto(
        await images.pickedPhoto('fresh.jpg'),
      );
      final old = DateTime.now().subtract(const Duration(hours: 1));
      for (final path in [kept, orphan]) {
        await File(images.service.absolutePath(path)).setLastModified(old);
      }

      expect((await repo.cleanUpOrphanPhotos()).valueOrNull, 1);
      expect(await images.storedPhotos(), {kept, fresh});
    });
  });

  group('delete', () {
    test('removes the item, its history, image rows and photo file', () async {
      final source = await images.pickedPhoto();
      final id = (await repo.createItem(
        ItemInput(
          name: 'Camera',
          roomName: 'Office',
          photo: ReplacePhoto(source),
        ),
      )).valueOrNull!.id;

      final result = await repo.deleteItem(id);
      expect(result.isSuccess, isTrue);
      expect((await repo.getItem(id)).failureOrNull, isA<NotFoundFailure>());
      expect(await database.db.query('item_events'), isEmpty);
      expect(await database.db.query('item_images'), isEmpty);
      expect(await images.storedPhotos(), isEmpty);
      expect(
        await database.db.query('locations'),
        hasLength(1),
        reason: 'rooms are kept for reuse',
      );
    });

    test('missing item is a NotFoundFailure', () async {
      expect(
        (await repo.deleteItem('nope')).failureOrNull,
        isA<NotFoundFailure>(),
      );
    });

    test('notifies listeners', () async {
      final id = await add('A');
      var events = 0;
      final sub = repo.changes.listen((_) => events++);
      await repo.deleteItem(id);
      await Future<void>.delayed(Duration.zero);
      expect(events, 1);
      await sub.cancel();
    });
  });

  group('filters and sorting', () {
    late String kitchenId;
    late String garageId;

    Future<String> roomId(String name) async =>
        (await database.db.query(
              'locations',
              where: 'name = ? AND parent_id IS NULL',
              whereArgs: [name],
            )).single['id']!
            as String;

    Future<List<String>> names(ItemQuery query) async =>
        (await repo.getItemSummaries(query)).valueOrNull!
            .map((s) => s.name)
            .toList();

    setUp(() async {
      final kitchenCat =
          (await database.db.query(
                'categories',
                where: 'name = ?',
                whereArgs: ['Kitchen'],
              )).first['id']!
              as String;
      await add('Drill', category: toolsId, room: 'Garage', storage: 'Shelf');
      await add('Hammer', category: toolsId, room: 'Garage', fav: true);
      await add(
        'Blender',
        category: kitchenCat,
        room: 'Kitchen',
        desc: 'Spare blade inside',
      );
      await add('Mystery box', room: 'Kitchen', storage: 'Pantry', fav: true);
      kitchenId = await roomId('Kitchen');
      garageId = await roomId('Garage');
    });

    test('by category', () async {
      expect(await names(ItemQuery(category: InCategory(toolsId))), [
        'Hammer',
        'Drill',
      ]);
    });

    test('items without a category', () async {
      expect(await names(const ItemQuery(category: NoCategory())), [
        'Mystery box',
      ]);
    });

    test('by room includes its storage spots', () async {
      expect(await names(ItemQuery(roomId: garageId)), ['Hammer', 'Drill']);
      expect(await names(ItemQuery(roomId: kitchenId)), [
        'Mystery box',
        'Blender',
      ]);
    });

    test('favorites only', () async {
      expect(await names(const ItemQuery(favoritesOnly: true)), [
        'Mystery box',
        'Hammer',
      ]);
    });

    test('newest first vs A–Z', () async {
      expect(await names(const ItemQuery()), [
        'Mystery box',
        'Blender',
        'Hammer',
        'Drill',
      ]);
      expect(await names(const ItemQuery(sort: ItemSort.nameAscending)), [
        'Blender',
        'Drill',
        'Hammer',
        'Mystery box',
      ]);
    });

    test('text matches name or description', () async {
      expect(await names(const ItemQuery(searchText: 'ham')), ['Hammer']);
      expect(await names(const ItemQuery(searchText: 'BLADE')), ['Blender']);
    });

    test('filters combine with each other and with text', () async {
      expect(
        await names(
          ItemQuery(
            roomId: garageId,
            favoritesOnly: true,
            category: InCategory(toolsId),
          ),
        ),
        ['Hammer'],
      );
      expect(await names(ItemQuery(roomId: kitchenId, searchText: 'pantry')), [
        'Mystery box',
      ]);
      expect(
        await names(ItemQuery(roomId: garageId, searchText: 'blender')),
        isEmpty,
      );
    });

    test('limit caps results after sorting', () async {
      expect(
        await names(const ItemQuery(sort: ItemSort.nameAscending, limit: 2)),
        ['Blender', 'Drill'],
      );
    });

    test('favorite changes are reflected by the favorites filter', () async {
      final drill = (await repo.getItemSummaries(
        const ItemQuery(searchText: 'drill'),
      )).valueOrNull!.single;
      await repo.setFavorite(drill.id, isFavorite: true);
      expect(await names(const ItemQuery(favoritesOnly: true)), [
        'Mystery box',
        'Hammer',
        'Drill',
      ]);
      await repo.setFavorite(drill.id, isFavorite: false);
      expect(await names(const ItemQuery(favoritesOnly: true)), hasLength(2));
    });
  });
}
