/// Everything a backup holds, independent of the file format.
///
/// Timestamps are epoch milliseconds and calendar dates `YYYY-MM-DD`
/// strings, exactly as stored, so a round trip changes nothing.
class BackupSnapshot {
  const BackupSnapshot({
    required this.createdAt,
    required this.schemaVersion,
    this.categories = const [],
    this.locations = const [],
    this.items = const [],
    this.reminders = const [],
  });

  final DateTime createdAt;

  /// Database schema version of the app that made the backup.
  final int schemaVersion;
  final List<BackupCategory> categories;

  /// Rooms (no parent) and storage spots.
  final List<BackupLocation> locations;
  final List<BackupItem> items;
  final List<BackupReminder> reminders;

  int get photoCount => items.where((i) => i.photo != null).length;

  BackupSnapshot withItems(List<BackupItem> items) => BackupSnapshot(
    createdAt: createdAt,
    schemaVersion: schemaVersion,
    categories: categories,
    locations: locations,
    items: items,
    reminders: reminders,
  );
}

class BackupCategory {
  const BackupCategory({
    required this.id,
    required this.name,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
    this.icon,
    this.color,
  });

  final String id;
  final String name;
  final String? icon;
  final int? color;
  final bool isDefault;
  final int createdAt;
  final int updatedAt;
}

class BackupLocation {
  const BackupLocation({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.parentId,
  });

  final String id;
  final String? parentId;
  final String name;
  final int createdAt;
  final int updatedAt;
}

class BackupItem {
  const BackupItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.isFavorite,
    required this.isArchived,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.categoryId,
    this.locationId,
    this.purchaseDate,
    this.warrantyExpiresOn,
    this.expiresOn,
    this.photo,
  });

  final String id;
  final String name;
  final String? description;
  final int quantity;
  final String? categoryId;
  final String? locationId;
  final bool isFavorite;
  final bool isArchived;
  final String? purchaseDate;
  final String? warrantyExpiresOn;
  final String? expiresOn;

  /// Where the photo is: a path inside the backup file (in a backup), or
  /// the app-relative photo path (when read from / written to the
  /// database). `null` = no photo.
  final String? photo;
  final int createdAt;
  final int updatedAt;

  BackupItem withPhoto(String? photo) => BackupItem(
    id: id,
    name: name,
    description: description,
    quantity: quantity,
    categoryId: categoryId,
    locationId: locationId,
    isFavorite: isFavorite,
    isArchived: isArchived,
    purchaseDate: purchaseDate,
    warrantyExpiresOn: warrantyExpiresOn,
    expiresOn: expiresOn,
    photo: photo,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

class BackupReminder {
  const BackupReminder({
    required this.id,
    required this.kind,
    required this.leadDays,
    required this.minuteOfDay,
    required this.isEnabled,
    required this.createdAt,
    required this.updatedAt,
    this.itemId,
    this.title,
    this.remindOn,
  });

  final String id;

  /// `warranty`, `expiry` or `custom`.
  final String kind;
  final String? itemId;
  final String? title;
  final String? remindOn;
  final int leadDays;
  final int minuteOfDay;
  final bool isEnabled;
  final int createdAt;
  final int updatedAt;
}
