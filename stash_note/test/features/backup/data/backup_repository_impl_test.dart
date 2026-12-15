import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:stash_note/core/database/app_database.dart';
import 'package:stash_note/core/error/exceptions.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/core/utils/id_generator.dart';
import 'package:stash_note/features/backup/data/codec/backup_format.dart';
import 'package:stash_note/features/backup/data/datasources/backup_local_data_source.dart';
import 'package:stash_note/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:stash_note/features/backup/domain/entities/backup_results.dart';
import 'package:stash_note/features/backup/domain/entities/backup_snapshot.dart';
import 'package:stash_note/features/items/data/datasources/item_local_data_source.dart';
import 'package:stash_note/features/items/data/repositories/item_repository_impl.dart';
import 'package:stash_note/features/items/domain/entities/item.dart';
import 'package:stash_note/features/items/domain/entities/item_input.dart';
import 'package:stash_note/features/items/domain/entities/item_query.dart';
import 'package:stash_note/features/items/domain/entities/photo_change.dart';
import 'package:stash_note/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stash_note/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder_input.dart';

import '../../../helpers/test_database.dart';
import '../../../helpers/test_images.dart';

/// Bytes that pass the JPEG signature check.
List<int> jpegBytes(int seed) => [
  0xFF,
  0xD8,
  0xFF,
  0xE0,
  ...List.filled(60, seed),
];

/// One simulated device: database, photo storage and repositories.
class Device {
  Device._(this.db, this.images, this.items, this.reminders, this.backups);

  final AppDatabase db;
  final TestImages images;
  final ItemRepositoryImpl items;
  final ReminderRepositoryImpl reminders;
  final BackupRepositoryImpl backups;

  static Future<Device> create({
    BackupLocalDataSource Function(AppDatabase, FakeClock)? source,
  }) async {
    final clock = FakeClock(DateTime(2026, 3, 1, 12));
    const ids = IdGenerator();
    final db = await openTestDatabase(clock: clock, ids: ids);
    final images = await TestImages.create();
    const logger = LoggerService();
    return Device._(
      db,
      images,
      ItemRepositoryImpl(
        ItemLocalDataSource(db, ids, clock, images.service.absolutePath),
        images.service,
        logger,
      ),
      ReminderRepositoryImpl(ReminderLocalDataSource(db, ids, clock), logger),
      BackupRepositoryImpl(
        source?.call(db, clock) ?? BackupLocalDataSource(db, ids, clock),
        images.service,
        clock,
        ids,
        logger,
        tempDirectory: () async => images.root,
      ),
    );
  }

  Future<String> photoSource(int seed) async {
    final file = File(p.join(images.root.path, 'picker', 'p$seed.jpg'));
    await file.parent.create(recursive: true);
    await file.writeAsBytes(jpegBytes(seed));
    return file.path;
  }

  Future<String> categoryId(String name) async =>
      (await db.db.query(
            'categories',
            where: 'name = ?',
            whereArgs: [name],
          )).single['id']!
          as String;

  Future<Item> addItem(
    String name, {
    String category = 'Tools',
    String room = 'Garage',
    String? spot,
    int? photoSeed,
    DateTime? warranty,
  }) async => value(
    await items.createItem(
      ItemInput(
        name: name,
        categoryId: await categoryId(category),
        roomName: room,
        storageName: spot,
        warrantyExpiresOn: warranty,
        photo: photoSeed == null
            ? const KeepPhoto()
            : ReplacePhoto(await photoSource(photoSeed)),
      ),
    ),
  );

  Future<List<Item>> allItems() async {
    final summaries = value(await items.getItemSummaries(const ItemQuery()));
    return [for (final s in summaries) value(await items.getItem(s.id))];
  }

  Future<void> dispose() async {
    await db.close();
    await images.dispose();
  }
}

T value<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Err(:final failure) => throw StateError(failure.message),
};

Failure failureOf(Result<Object?> result) => switch (result) {
  Err(:final failure) => failure,
  Success() => throw StateError('expected a failure'),
};

void main() {
  late Device a;
  late Device b;

  setUp(() async {
    a = await Device.create();
    b = await Device.create();
  });
  tearDown(() async {
    await a.dispose();
    await b.dispose();
  });

  Future<String> exportFrom(Device d) async =>
      value(await d.backups.createBackup()).path;

  group('export', () {
    test('writes a versioned zip with data and photos', () async {
      await a.addItem('Drill', spot: 'Shelf', photoSeed: 1);
      await a.addItem('Saw');

      final file = value(await a.backups.createBackup());

      expect(file.itemCount, 2);
      expect(file.photoCount, 1);
      expect(file.missingPhotoCount, 0);
      expect(file.fileName, 'StashNote-backup-2026-03-01-1200.zip');
      final archive = ZipDecoder().decodeBytes(
        await File(file.path).readAsBytes(),
      );
      final json = jsonDecode(
        utf8.decode(archive.findFile('backup.json')!.content),
      ) as Map<String, Object?>;
      expect(json['format'], BackupFormat.formatId);
      expect(json['version'], BackupFormat.version);
      expect(json['schemaVersion'], AppDatabase.schemaVersion);
      final photos = archive.where((f) => f.name.startsWith('images/'));
      expect(photos, hasLength(1));
      expect(photos.single.content, jpegBytes(1));

      await a.backups.deleteBackupFile(file.path);
      expect(File(file.path).existsSync(), isFalse);
    });

    test('a missing photo file is left out and reported', () async {
      final item = await a.addItem('Drill', photoSeed: 1);
      await File(item.photoPath!).delete();

      final file = value(await a.backups.createBackup());

      expect(file.photoCount, 0);
      expect(file.missingPhotoCount, 1);
      final restored = value(
        await b.backups.restoreBackup(file.path, DuplicatePolicy.keepExisting),
      );
      expect(restored.itemsAdded, 1);
      expect((await b.allItems()).single.photoPath, isNull);
    });
  });

  group('restore to another device', () {
    test('restores items, places, categories, photos and reminders', () async {
      final drill = await a.addItem(
        'Drill',
        spot: 'Shelf',
        photoSeed: 7,
        warranty: DateTime(2027, 1, 31),
      );
      await a.addItem('Passport', category: 'Documents', room: 'Bedroom');
      value(
        await a.reminders.createReminder(
          ReminderInput(kind: ReminderKind.warranty, itemId: drill.id),
        ),
      );
      value(
        await a.reminders.createReminder(
          ReminderInput(
            kind: ReminderKind.custom,
            title: 'Renew passport',
            customDate: DateTime(2026, 6, 1),
          ),
        ),
      );
      // Device B already has a reminder, so ids must not clash.
      value(
        await b.reminders.createReminder(
          ReminderInput(
            kind: ReminderKind.custom,
            title: 'Existing',
            customDate: DateTime(2026, 5, 1),
          ),
        ),
      );
      final path = await exportFrom(a);

      final preview = value(await b.backups.inspectBackup(path));
      expect(preview.itemCount, 2);
      expect(preview.photoCount, 1);
      expect(preview.reminderCount, 2);
      expect(preview.hasDuplicates, isFalse);

      final summary = value(
        await b.backups.restoreBackup(path, DuplicatePolicy.keepExisting),
      );
      expect(summary.itemsAdded, 2);
      expect(summary.remindersAdded, 2);
      expect(summary.photosRestored, 1);
      expect(summary.photosMissing, 0);

      final items = {for (final i in await b.allItems()) i.name: i};
      final restored = items['Drill']!;
      expect(restored.id, drill.id);
      expect(restored.roomName, 'Garage');
      expect(restored.storageName, 'Shelf');
      expect(restored.warrantyExpiresOn, DateTime(2027, 1, 31));
      expect(restored.createdAt, drill.createdAt);
      // Categories are matched by name (each device seeded its own ids).
      expect(restored.categoryId, await b.categoryId('Tools'));
      expect(items['Passport']!.categoryId, await b.categoryId('Documents'));
      expect(await File(restored.photoPath!).readAsBytes(), jpegBytes(7));
      expect(restored.photoPath, isNot(drill.photoPath));
      expect(await b.db.db.query('categories'), hasLength(7));

      final reminders = value(await b.reminders.getReminders());
      expect(reminders, hasLength(3));
      expect(
        reminders.map((r) => r.notificationId).toSet(),
        hasLength(3),
        reason: 'fresh notification ids',
      );
      final warranty = reminders.singleWhere(
        (r) => r.kind == ReminderKind.warranty,
      );
      expect(warranty.itemName, 'Drill');
      expect(warranty.itemDate, DateTime(2027, 1, 31));
    });

    test('rooms and spots are merged by name', () async {
      await a.addItem('Drill', spot: 'Shelf');
      await b.addItem('Hammer', room: 'garage', spot: 'shelf');
      final path = await exportFrom(a);

      value(await b.backups.restoreBackup(path, DuplicatePolicy.keepExisting));

      final rooms = await b.db.db.query(
        'locations',
        where: 'parent_id IS NULL',
      );
      expect(rooms, hasLength(1), reason: 'no second "Garage"');
      final items = await b.allItems();
      expect(items.map((i) => i.locationId).toSet(), hasLength(1));
    });

    test('restoring the same backup twice changes nothing new', () async {
      await a.addItem('Drill', photoSeed: 1);
      final path = await exportFrom(a);
      value(await b.backups.restoreBackup(path, DuplicatePolicy.keepExisting));
      final photosBefore = await b.images.storedPhotos();

      final preview = value(await b.backups.inspectBackup(path));
      expect(preview.duplicateItemCount, 1);
      final again = value(
        await b.backups.restoreBackup(path, DuplicatePolicy.keepExisting),
      );

      expect(again.itemsAdded, 0);
      expect(again.itemsSkipped, 1);
      expect(again.photosRestored, 0, reason: 'skipped items copy nothing');
      expect(await b.allItems(), hasLength(1));
      expect(await b.images.storedPhotos(), photosBefore);
    });
  });

  group('duplicate item ids', () {
    late Item original;
    late String path;

    setUp(() async {
      // Back up, then change the item on this device.
      original = await a.addItem(
        'Drill',
        photoSeed: 1,
        warranty: DateTime(2027, 1, 31),
      );
      value(
        await a.reminders.createReminder(
          ReminderInput(
            kind: ReminderKind.warranty,
            itemId: original.id,
            leadDays: 7,
          ),
        ),
      );
      path = await exportFrom(a);
      value(
        await a.items.updateItem(
          original.id,
          ItemInput(
            name: 'Drill (edited)',
            categoryId: await a.categoryId('Tools'),
            roomName: 'Garage',
            warrantyExpiresOn: DateTime(2027, 1, 31),
            photo: ReplacePhoto(await a.photoSource(2)),
          ),
        ),
      );
      final reminder = value(await a.reminders.getReminders()).single;
      value(
        await a.reminders.updateReminder(
          reminder.id,
          ReminderInput(
            kind: ReminderKind.warranty,
            itemId: original.id,
            leadDays: 30,
          ),
        ),
      );
      await a.addItem('New since backup');
    });

    test('preview counts them', () async {
      final preview = value(await a.backups.inspectBackup(path));
      expect(preview.duplicateItemCount, 1);
      expect(preview.duplicateReminderCount, 1);
      expect(preview.hasDuplicates, isTrue);
    });

    test('keep existing: this device’s version stays', () async {
      final photosBefore = await a.images.storedPhotos();
      final summary = value(
        await a.backups.restoreBackup(path, DuplicatePolicy.keepExisting),
      );
      expect(summary.itemsSkipped, 1);
      expect(summary.itemsAdded, 0);
      expect(summary.remindersSkipped, 1);
      final item = value(await a.items.getItem(original.id));
      expect(item.name, 'Drill (edited)');
      expect(await File(item.photoPath!).readAsBytes(), jpegBytes(2));
      expect(value(await a.reminders.getReminders()).single.leadDays, 30);
      expect(await a.images.storedPhotos(), photosBefore);
    });

    test('replace existing: the backup’s version wins', () async {
      final editedPhoto = value(await a.items.getItem(original.id)).photoPath!;
      final summary = value(
        await a.backups.restoreBackup(path, DuplicatePolicy.replaceExisting),
      );
      expect(summary.itemsReplaced, 1);
      expect(summary.remindersAdded, 1);
      final item = value(await a.items.getItem(original.id));
      expect(item.name, 'Drill');
      expect(await File(item.photoPath!).readAsBytes(), jpegBytes(1));
      expect(
        File(editedPhoto).existsSync(),
        isFalse,
        reason: 'the replaced photo is deleted',
      );
      expect(await a.images.storedPhotos(), hasLength(1));
      final reminders = value(await a.reminders.getReminders());
      expect(reminders.single.leadDays, 7);
      // Items not in the backup are untouched.
      expect(
        (await a.allItems()).map((i) => i.name),
        contains('New since backup'),
      );
    });
  });

  group('invalid files', () {
    Future<String> writeFile(String name, List<int> bytes) async {
      final file = File(p.join(b.images.root.path, name));
      await file.writeAsBytes(bytes);
      return file.path;
    }

    Future<String> writeZip(Map<String, List<int>> entries) async {
      final archive = Archive();
      for (final MapEntry(:key, :value) in entries.entries) {
        archive.add(ArchiveFile.bytes(key, value));
      }
      return writeFile('custom.zip', ZipEncoder().encode(archive));
    }

    Matcher validation(String text) => isA<ValidationFailure>().having(
      (f) => f.message,
      'message',
      contains(text),
    );

    test('not a zip', () async {
      final path = await writeFile('notes.txt', utf8.encode('hello'));
      expect(
        failureOf(await b.backups.inspectBackup(path)),
        validation('isn’t a StashNote backup'),
      );
    });

    test('a zip without backup data', () async {
      final path = await writeZip({'readme.txt': utf8.encode('hi')});
      expect(
        failureOf(await b.backups.inspectBackup(path)),
        validation('isn’t a StashNote backup'),
      );
    });

    test('unreadable JSON', () async {
      final path = await writeZip({'backup.json': utf8.encode('{"format":')});
      expect(
        failureOf(await b.backups.inspectBackup(path)),
        validation('can’t be read'),
      );
    });

    test('an invalid record is rejected and nothing is restored', () async {
      await a.addItem('Drill');
      final archive = ZipDecoder().decodeBytes(
        await File(await exportFrom(a)).readAsBytes(),
      );
      final json = jsonDecode(
        utf8.decode(archive.findFile('backup.json')!.content),
      ) as Map<String, Object?>;
      ((json['items']! as List).single as Map)['quantity'] = -3;
      final path = await writeZip({
        'backup.json': utf8.encode(jsonEncode(json)),
      });

      expect(
        failureOf(
          await b.backups.restoreBackup(path, DuplicatePolicy.keepExisting),
        ),
        validation('Item 1 has an invalid “quantity”'),
      );
      expect(await b.allItems(), isEmpty);
    });

    test('a photo that is not an image counts as missing', () async {
      await a.addItem('Drill', photoSeed: 1);
      final archive = ZipDecoder().decodeBytes(
        await File(await exportFrom(a)).readAsBytes(),
      );
      final entries = {
        for (final f in archive)
          f.name: f.name.startsWith('images/')
              ? utf8.encode('#!/bin/sh not a photo')
              : f.content,
      };
      final path = await writeZip(entries);

      final summary = value(
        await b.backups.restoreBackup(path, DuplicatePolicy.keepExisting),
      );
      expect(summary.photosMissing, 1);
      expect(summary.photosRestored, 0);
      expect((await b.allItems()).single.photoPath, isNull);
      expect(await b.images.storedPhotos(), isEmpty);
    });
  });

  test('a failed database write leaves no copied photos behind', () async {
    final failing = await Device.create(
      source: (db, clock) => _FailingSource(db, clock),
    );
    addTearDown(failing.dispose);
    await a.addItem('Drill', photoSeed: 1);
    final path = await exportFrom(a);

    final result = await failing.backups.restoreBackup(
      path,
      DuplicatePolicy.keepExisting,
    );

    expect(failureOf(result), isA<DatabaseFailure>());
    expect(await failing.images.storedPhotos(), isEmpty);
    expect(
      failing.images.root.listSync().whereType<Directory>().where(
        (d) => p.basename(d.path).startsWith('restore-'),
      ),
      isEmpty,
      reason: 'staging folder removed',
    );
  });
}

class _FailingSource extends BackupLocalDataSource {
  _FailingSource(AppDatabase db, FakeClock clock)
    : super(db, const IdGenerator(), clock);

  @override
  Future<RestoreOutcome> restore(
    BackupSnapshot snapshot,
    DuplicatePolicy policy,
  ) async {
    throw const LocalDatabaseException('disk I/O error');
  }
}
