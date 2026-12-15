import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/core/database/app_database.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/features/items/data/datasources/item_local_data_source.dart';
import 'package:stash_note/features/items/data/repositories/item_repository_impl.dart';
import 'package:stash_note/features/items/domain/entities/item_input.dart';
import 'package:stash_note/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stash_note/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stash_note/features/locations/domain/entities/room.dart';

import '../../../helpers/test_database.dart';
import '../../../helpers/test_images.dart';

void main() {
  late AppDatabase database;
  late TestImages images;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;

  setUp(() async {
    final clock = FakeClock();
    final ids = SequentialIds();
    database = await openTestDatabase(clock: clock, ids: ids);
    images = await TestImages.create();
    items = ItemRepositoryImpl(
      ItemLocalDataSource(database, ids, clock, images.service.absolutePath),
      images.service,
      const LoggerService(),
    );
    locations = LocationRepositoryImpl(
      LocationLocalDataSource(database),
      const LoggerService(),
    );
  });
  tearDown(() async {
    await database.close();
    await images.dispose();
  });

  Future<void> add(String room, [String? storage]) => items.createItem(
    ItemInput(name: 'Thing', roomName: room, storageName: storage),
  );

  test('no rooms on a fresh install', () async {
    expect((await locations.getRooms()).valueOrNull, isEmpty);
  });

  test('rooms sorted by name with their storage spots', () async {
    await add('kitchen', 'Pantry');
    await add('Bedroom', 'Wardrobe');
    await add('Bedroom', 'drawer');
    await add('Garage');

    final rooms = (await locations.getRooms()).valueOrNull!;
    expect(rooms.map((r) => r.name), ['Bedroom', 'Garage', 'kitchen']);
    expect(rooms[0].storageSpots, ['drawer', 'Wardrobe']);
    expect(rooms[1].storageSpots, isEmpty);
    expect(rooms[2].storageSpots, ['Pantry']);
    expect(rooms.first, isA<Room>());
  });

  test('a database error becomes a Failure, not an exception', () async {
    await database.close();
    expect((await locations.getRooms()).isSuccess, isFalse);
  });
}
