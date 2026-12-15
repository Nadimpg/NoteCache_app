/// Lightweight item data for lists.
class ItemSummary {
  const ItemSummary({
    required this.id,
    required this.name,
    required this.quantity,
    required this.isFavorite,
    required this.createdAt,
    this.categoryName,
    this.categoryIconKey,
    this.roomName,
    this.storageName,
    this.photoPath,
  });

  final String id;
  final String name;
  final int quantity;
  final bool isFavorite;
  final DateTime createdAt;
  final String? categoryName;
  final String? categoryIconKey;
  final String? roomName;
  final String? storageName;

  /// Absolute path of the photo file, if any.
  final String? photoPath;

  /// "Bedroom › Wardrobe", "Bedroom", or `null` when not placed.
  String? get locationPath => switch ((roomName, storageName)) {
    (final room?, final spot?) => '$room › $spot',
    (final room?, null) => room,
    _ => null,
  };

  @override
  bool operator ==(Object other) =>
      other is ItemSummary &&
      other.id == id &&
      other.name == name &&
      other.quantity == quantity &&
      other.isFavorite == isFavorite &&
      other.createdAt == createdAt &&
      other.categoryName == categoryName &&
      other.categoryIconKey == categoryIconKey &&
      other.roomName == roomName &&
      other.storageName == storageName &&
      other.photoPath == photoPath;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    quantity,
    isFavorite,
    createdAt,
    categoryName,
    categoryIconKey,
    roomName,
    storageName,
    photoPath,
  );
}
