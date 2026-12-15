import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/features/backup/data/codec/backup_codec.dart';
import 'package:stash_note/features/backup/data/codec/backup_format.dart';
import 'package:stash_note/features/backup/domain/entities/backup_snapshot.dart';

void main() {
  final snapshot = BackupSnapshot(
    createdAt: DateTime.utc(2026, 12, 14, 22, 40),
    schemaVersion: 3,
    categories: const [
      BackupCategory(
        id: 'c1',
        name: 'Tools',
        icon: 'tools',
        isDefault: true,
        createdAt: 1,
        updatedAt: 2,
      ),
    ],
    locations: const [
      BackupLocation(id: 'room', name: 'Garage', createdAt: 1, updatedAt: 1),
      BackupLocation(
        id: 'spot',
        parentId: 'room',
        name: 'Shelf',
        createdAt: 1,
        updatedAt: 1,
      ),
    ],
    items: const [
      BackupItem(
        id: 'i1',
        name: 'Drill',
        description: 'Cordless',
        quantity: 2,
        categoryId: 'c1',
        locationId: 'spot',
        isFavorite: true,
        isArchived: false,
        purchaseDate: '2024-05-01',
        warrantyExpiresOn: '2027-01-31',
        photo: 'images/abc-123.jpg',
        createdAt: 10,
        updatedAt: 20,
      ),
    ],
    reminders: const [
      BackupReminder(
        id: 'r1',
        kind: 'warranty',
        itemId: 'i1',
        leadDays: 7,
        minuteOfDay: 540,
        isEnabled: true,
        createdAt: 1,
        updatedAt: 1,
      ),
      BackupReminder(
        id: 'r2',
        kind: 'custom',
        title: 'Renew passport',
        remindOn: '2026-06-01',
        leadDays: 0,
        minuteOfDay: 600,
        isEnabled: false,
        createdAt: 1,
        updatedAt: 1,
      ),
    ],
  );

  /// The encoded JSON as a mutable structure (as read from a file).
  Map<String, Object?> json() =>
      jsonDecode(jsonEncode(BackupCodec.encode(snapshot)))
          as Map<String, Object?>;

  Map<String, Object?> first(Map<String, Object?> j, String list) =>
      (j[list]! as List).first as Map<String, Object?>;

  void rejects(Map<String, Object?> j, String message) => expect(
    () => BackupCodec.decode(j),
    throwsA(
      isA<BackupFormatException>().having(
        (e) => e.message,
        'message',
        contains(message),
      ),
    ),
  );

  test('round trip keeps every field', () {
    final decoded = BackupCodec.decode(json());
    expect(decoded.createdAt, snapshot.createdAt);
    expect(decoded.schemaVersion, 3);
    expect(BackupCodec.encode(decoded), BackupCodec.encode(snapshot));
  });

  test('is tagged with format and version', () {
    final j = json();
    expect(j['format'], 'stashnote.backup');
    expect(j['version'], BackupFormat.version);
  });

  test('missing lists are treated as empty', () {
    final j = json()
      ..remove('reminders')
      ..remove('locations');
    first(j, 'items')['locationId'] = null;
    final decoded = BackupCodec.decode(j);
    expect(decoded.reminders, isEmpty);
    expect(decoded.locations, isEmpty);
  });

  group('rejects', () {
    test('other JSON', () {
      rejects({'hello': 'world'}, 'isn’t a StashNote backup');
      expect(
        () => BackupCodec.decode([1, 2]),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('a newer format version', () {
      rejects(json()..['version'] = BackupFormat.version + 1, 'newer version');
    });

    test('a missing version', () {
      rejects(json()..remove('version'), 'version is missing');
    });

    test('a bad creation date', () {
      rejects(json()..['createdAt'] = 'yesterday', 'invalid creation date');
    });

    test('a list that is not a list', () {
      rejects(json()..['items'] = {'a': 1}, '“items” is not a list');
    });

    test('blank or too long names', () {
      final j = json();
      first(j, 'items')['name'] = '   ';
      rejects(j, 'Item 1 has an invalid name');
      first(j, 'items')['name'] = 'x' * 81;
      rejects(j, 'Item 1 has an invalid name');
    });

    test('wrong types', () {
      final j = json();
      first(j, 'items')['quantity'] = '2';
      rejects(j, 'Item 1 has an invalid “quantity”');
      first(j, 'items')['quantity'] = 2;
      first(j, 'items')['isFavorite'] = 1;
      rejects(j, 'Item 1 has an invalid “isFavorite”');
    });

    test('impossible dates', () {
      final j = json();
      first(j, 'items')['expiresOn'] = '2026-02-30';
      rejects(j, 'invalid date “expiresOn”');
      first(j, 'items')['expiresOn'] = '30/01/2026';
      rejects(j, 'invalid date “expiresOn”');
    });

    test('unsafe or odd photo paths', () {
      for (final photo in [
        '../evil.jpg',
        'images/../../evil.jpg',
        'images/sub/x.jpg',
        '/etc/passwd',
        'images/script.sh',
        'images/.hidden.jpg',
      ]) {
        final j = json();
        first(j, 'items')['photo'] = photo;
        rejects(j, 'invalid photo reference');
      }
    });

    test('duplicate ids', () {
      final j = json();
      (j['items']! as List).add(first(j, 'items'));
      rejects(j, 'two items share the id “i1”');
    });

    test('references to missing records', () {
      var j = json();
      first(j, 'items')['categoryId'] = 'nope';
      rejects(j, 'refers to a missing category');

      j = json();
      first(j, 'items')['locationId'] = 'nope';
      rejects(j, 'refers to a missing place');

      j = json();
      first(j, 'reminders')['itemId'] = 'nope';
      rejects(j, 'refers to a missing item');
    });

    test('place cycles and missing parents', () {
      var j = json();
      first(j, 'locations')['parentId'] = 'spot'; // room ↔ spot
      rejects(j, 'invalid parent');

      j = json();
      first(j, 'locations')['parentId'] = 'ghost';
      rejects(j, 'invalid parent');
    });

    test('invalid reminders', () {
      var j = json();
      first(j, 'reminders')['kind'] = 'birthday';
      rejects(j, 'unknown type');

      j = json();
      first(j, 'reminders')['itemId'] = null;
      rejects(j, 'missing its item');

      j = json();
      ((j['reminders']! as List)[1] as Map)['title'] = null;
      rejects(j, 'needs a title and a date');

      j = json();
      first(j, 'reminders')['minuteOfDay'] = 1440;
      rejects(j, 'invalid “minuteOfDay”');

      j = json();
      (j['reminders']! as List).add({...first(j, 'reminders'), 'id': 'r3'});
      rejects(j, 'two reminders of the same type');
    });
  });
}
