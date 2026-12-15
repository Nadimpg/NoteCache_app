/// A belonging the user has stashed.
class Item {
  const Item({
    required this.id,
    required this.name,
    required this.quantity,
    required this.isFavorite,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.categoryId,
    this.locationId,
    this.roomName,
    this.storageName,
    this.photoPath,
    this.purchaseDate,
    this.warrantyExpiresOn,
    this.expiresOn,
  });

  final String id;
  final String name;
  final String? description;
  final int quantity;
  final String? categoryId;

  /// The most specific place it is stored (storage spot, else room).
  final String? locationId;
  final String? roomName;

  /// Specific spot inside [roomName], e.g. "Wardrobe".
  final String? storageName;

  /// Absolute path of the photo file, if any.
  final String? photoPath;
  final bool isFavorite;
  final DateTime? purchaseDate;
  final DateTime? warrantyExpiresOn;
  final DateTime? expiresOn;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is Item &&
      other.id == id &&
      other.name == name &&
      other.description == description &&
      other.quantity == quantity &&
      other.categoryId == categoryId &&
      other.locationId == locationId &&
      other.roomName == roomName &&
      other.storageName == storageName &&
      other.photoPath == photoPath &&
      other.isFavorite == isFavorite &&
      other.purchaseDate == purchaseDate &&
      other.warrantyExpiresOn == warrantyExpiresOn &&
      other.expiresOn == expiresOn &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    quantity,
    categoryId,
    locationId,
    roomName,
    storageName,
    photoPath,
    isFavorite,
    purchaseDate,
    warrantyExpiresOn,
    expiresOn,
    createdAt,
    updatedAt,
  );
}
