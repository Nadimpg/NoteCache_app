import '../../../../core/utils/calendar_date.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/backup_snapshot.dart';
import 'backup_format.dart';

/// Converts a [BackupSnapshot] to and from the JSON stored in
/// `backup.json`, validating everything on the way in.
///
/// Decoding is all-or-nothing: the first problem throws a
/// [BackupFormatException] whose message says what is wrong, so nothing
/// is restored from a damaged file.
abstract final class BackupCodec {
  static Map<String, Object?> encode(BackupSnapshot s) => {
    'format': BackupFormat.formatId,
    'version': BackupFormat.version,
    'createdAt': s.createdAt.toUtc().toIso8601String(),
    'schemaVersion': s.schemaVersion,
    'categories': [
      for (final c in s.categories)
        {
          'id': c.id,
          'name': c.name,
          'icon': c.icon,
          'color': c.color,
          'isDefault': c.isDefault,
          'createdAt': c.createdAt,
          'updatedAt': c.updatedAt,
        },
    ],
    'locations': [
      for (final l in s.locations)
        {
          'id': l.id,
          'parentId': l.parentId,
          'name': l.name,
          'createdAt': l.createdAt,
          'updatedAt': l.updatedAt,
        },
    ],
    'items': [
      for (final i in s.items)
        {
          'id': i.id,
          'name': i.name,
          'description': i.description,
          'quantity': i.quantity,
          'categoryId': i.categoryId,
          'locationId': i.locationId,
          'isFavorite': i.isFavorite,
          'isArchived': i.isArchived,
          'purchaseDate': i.purchaseDate,
          'warrantyExpiresOn': i.warrantyExpiresOn,
          'expiresOn': i.expiresOn,
          'photo': i.photo,
          'createdAt': i.createdAt,
          'updatedAt': i.updatedAt,
        },
    ],
    'reminders': [
      for (final r in s.reminders)
        {
          'id': r.id,
          'kind': r.kind,
          'itemId': r.itemId,
          'title': r.title,
          'remindOn': r.remindOn,
          'leadDays': r.leadDays,
          'minuteOfDay': r.minuteOfDay,
          'isEnabled': r.isEnabled,
          'createdAt': r.createdAt,
          'updatedAt': r.updatedAt,
        },
    ],
  };

  static BackupSnapshot decode(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const BackupFormatException('This file isn’t a StashNote backup.');
    }
    if (json['format'] != BackupFormat.formatId) {
      throw const BackupFormatException('This file isn’t a StashNote backup.');
    }
    final version = json['version'];
    if (version is! int || version < 1) {
      throw const BackupFormatException(
        'This backup is damaged: its version is missing.',
      );
    }
    if (version > BackupFormat.version) {
      throw const BackupFormatException(
        'This backup was made by a newer version of StashNote. Update the '
        'app to restore it.',
      );
    }
    final r = _Reader(json, 'The backup');
    final createdAt = DateTime.tryParse(r.string('createdAt'));
    if (createdAt == null) r.fail('has an invalid creation date');

    final categories = [
      for (final (i, m) in _records(json, 'categories'))
        _category(_Reader(m, 'Category ${i + 1}')),
    ];
    final locations = [
      for (final (i, m) in _records(json, 'locations'))
        _location(_Reader(m, 'Place ${i + 1}')),
    ];
    final items = [
      for (final (i, m) in _records(json, 'items'))
        _item(_Reader(m, 'Item ${i + 1}')),
    ];
    final reminders = [
      for (final (i, m) in _records(json, 'reminders'))
        _reminder(_Reader(m, 'Reminder ${i + 1}')),
    ];

    final snapshot = BackupSnapshot(
      createdAt: createdAt,
      schemaVersion: r.integer('schemaVersion', min: 1),
      categories: categories,
      locations: locations,
      items: items,
      reminders: reminders,
    );
    _checkReferences(snapshot);
    return snapshot;
  }

  static List<(int, Map<String, Object?>)> _records(
    Map<String, Object?> json,
    String key,
  ) {
    final list = json[key];
    if (list == null) return const [];
    if (list is! List) {
      throw BackupFormatException(
        'This backup is damaged: “$key” is not a list.',
      );
    }
    if (list.length > BackupFormat.maxRecords) {
      throw BackupFormatException('This backup has too many $key.');
    }
    return [
      for (final (i, e) in list.indexed)
        if (e is Map<String, Object?>)
          (i, e)
        else
          throw BackupFormatException(
            'This backup is damaged: entry ${i + 1} of “$key” is invalid.',
          ),
    ];
  }

  static BackupCategory _category(_Reader r) => BackupCategory(
    id: r.id('id'),
    name: r.name('name'),
    icon: r.optionalString('icon', maxLength: 40),
    color: r.optionalInteger('color'),
    isDefault: r.boolean('isDefault'),
    createdAt: r.timestamp('createdAt'),
    updatedAt: r.timestamp('updatedAt'),
  );

  static BackupLocation _location(_Reader r) => BackupLocation(
    id: r.id('id'),
    parentId: r.optionalId('parentId'),
    name: r.name('name'),
    createdAt: r.timestamp('createdAt'),
    updatedAt: r.timestamp('updatedAt'),
  );

  static BackupItem _item(_Reader r) {
    final photo = r.optionalString('photo', maxLength: 120);
    if (photo != null && !BackupFormat.photoPath.hasMatch(photo)) {
      r.fail('has an invalid photo reference');
    }
    return BackupItem(
      id: r.id('id'),
      name: r.name('name'),
      description: r.optionalString(
        'description',
        maxLength: Validators.descriptionMaxLength,
      ),
      quantity: r.integer('quantity', min: 0, max: Validators.maxQuantity),
      categoryId: r.optionalId('categoryId'),
      locationId: r.optionalId('locationId'),
      isFavorite: r.boolean('isFavorite'),
      isArchived: r.boolean('isArchived'),
      purchaseDate: r.optionalDate('purchaseDate'),
      warrantyExpiresOn: r.optionalDate('warrantyExpiresOn'),
      expiresOn: r.optionalDate('expiresOn'),
      photo: photo,
      createdAt: r.timestamp('createdAt'),
      updatedAt: r.timestamp('updatedAt'),
    );
  }

  static BackupReminder _reminder(_Reader r) {
    final kind = r.string('kind');
    if (!const {'warranty', 'expiry', 'custom'}.contains(kind)) {
      r.fail('has an unknown type');
    }
    final reminder = BackupReminder(
      id: r.id('id'),
      kind: kind,
      itemId: r.optionalId('itemId'),
      title: r.optionalString('title', maxLength: Validators.nameMaxLength),
      remindOn: r.optionalDate('remindOn'),
      leadDays: r.integer('leadDays', min: 0, max: 365),
      minuteOfDay: r.integer('minuteOfDay', min: 0, max: 24 * 60 - 1),
      isEnabled: r.boolean('isEnabled'),
      createdAt: r.timestamp('createdAt'),
      updatedAt: r.timestamp('updatedAt'),
    );
    if (kind == 'custom') {
      if ((reminder.title ?? '').trim().isEmpty || reminder.remindOn == null) {
        r.fail('needs a title and a date');
      }
    } else if (reminder.itemId == null) {
      r.fail('is missing its item');
    }
    return reminder;
  }

  static void _unique(Iterable<String> ids, String what) {
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) {
        throw BackupFormatException(
          'This backup is damaged: two $what share the id “$id”.',
        );
      }
    }
  }

  static void _checkReferences(BackupSnapshot s) {
    _unique(s.categories.map((c) => c.id), 'categories');
    _unique(s.locations.map((l) => l.id), 'places');
    _unique(s.items.map((i) => i.id), 'items');
    _unique(s.reminders.map((r) => r.id), 'reminders');

    final categoryIds = {for (final c in s.categories) c.id};
    final locations = {for (final l in s.locations) l.id: l};
    final itemIds = {for (final i in s.items) i.id};

    for (final l in s.locations) {
      // Walk up: every parent must exist, without cycles, max depth 6.
      var current = l;
      for (var depth = 1; current.parentId != null; depth++) {
        final parent = locations[current.parentId];
        if (parent == null || depth >= 6) {
          throw BackupFormatException(
            'This backup is damaged: the place “${l.name}” has an invalid '
            'parent.',
          );
        }
        current = parent;
      }
    }
    for (final i in s.items) {
      if (i.categoryId != null && !categoryIds.contains(i.categoryId)) {
        throw BackupFormatException(
          'This backup is damaged: the item “${i.name}” refers to a missing '
          'category.',
        );
      }
      if (i.locationId != null && !locations.containsKey(i.locationId)) {
        throw BackupFormatException(
          'This backup is damaged: the item “${i.name}” refers to a missing '
          'place.',
        );
      }
    }
    final itemKinds = <String>{};
    for (final r in s.reminders) {
      if (r.itemId != null && !itemIds.contains(r.itemId)) {
        throw const BackupFormatException(
          'This backup is damaged: a reminder refers to a missing item.',
        );
      }
      if (r.kind != 'custom' && !itemKinds.add('${r.itemId}/${r.kind}')) {
        throw const BackupFormatException(
          'This backup is damaged: an item has two reminders of the same '
          'type.',
        );
      }
    }
  }
}

/// Typed field access with readable errors ("Item 3 has an invalid
/// quantity.").
class _Reader {
  _Reader(this._map, this._label);

  final Map<String, Object?> _map;
  final String _label;

  Never fail(String problem) =>
      throw BackupFormatException('This backup is damaged: $_label $problem.');

  String string(String key) {
    final v = _map[key];
    if (v is! String) fail('is missing “$key”');
    return v;
  }

  String? optionalString(String key, {required int maxLength}) {
    final v = _map[key];
    if (v == null) return null;
    if (v is! String || v.length > maxLength) fail('has an invalid “$key”');
    return v;
  }

  String id(String key) {
    final v = _map[key];
    if (v is! String || v.isEmpty || v.length > BackupFormat.maxIdLength) {
      fail('has an invalid id');
    }
    return v;
  }

  String? optionalId(String key) => _map[key] == null ? null : id(key);

  String name(String key) {
    final v = _map[key];
    if (v is! String || Validators.requiredName(v, 'x') != null) {
      fail('has an invalid name');
    }
    return v.trim();
  }

  int integer(String key, {int? min, int? max}) {
    final v = _map[key];
    if (v is! int || (min != null && v < min) || (max != null && v > max)) {
      fail('has an invalid “$key”');
    }
    return v;
  }

  int? optionalInteger(String key) => _map[key] == null ? null : integer(key);

  int timestamp(String key) => integer(key, min: 0);

  bool boolean(String key) {
    final v = _map[key];
    if (v is! bool) fail('has an invalid “$key”');
    return v;
  }

  /// A real calendar date in `YYYY-MM-DD` form.
  String? optionalDate(String key) {
    final v = _map[key];
    if (v == null) return null;
    if (v is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v) ||
        CalendarDate.toDb(CalendarDate.fromDb(v)) != v) {
      fail('has an invalid date “$key”');
    }
    return v;
  }
}
