import '../../../../core/utils/calendar_date.dart';
import 'photo_change.dart';

/// Editable fields of an item, as entered by the user. Use cases validate
/// and normalize it before it reaches the repository.
class ItemInput {
  const ItemInput({
    required this.name,
    this.description,
    this.quantity = 1,
    this.categoryId,
    this.roomName,
    this.storageName,
    this.purchaseDate,
    this.warrantyExpiresOn,
    this.expiresOn,
    this.isFavorite = false,
    this.photo = const KeepPhoto(),
  });

  final String name;
  final String? description;
  final int quantity;
  final String? categoryId;

  /// Room name; created on save if it doesn't exist yet.
  final String? roomName;

  /// Optional spot inside the room; created on save if new.
  final String? storageName;
  final DateTime? purchaseDate;
  final DateTime? warrantyExpiresOn;
  final DateTime? expiresOn;
  final bool isFavorite;
  final PhotoChange photo;

  /// Trimmed copy; blank optional text becomes `null`; dates lose their
  /// time of day.
  ItemInput normalized() {
    String? clean(String? value) {
      final text = value?.trim();
      return (text == null || text.isEmpty) ? null : text;
    }

    DateTime? day(DateTime? value) =>
        value == null ? null : CalendarDate.dateOnly(value);

    return ItemInput(
      name: name.trim(),
      description: clean(description),
      quantity: quantity,
      categoryId: categoryId,
      roomName: clean(roomName),
      storageName: clean(storageName),
      purchaseDate: day(purchaseDate),
      warrantyExpiresOn: day(warrantyExpiresOn),
      expiresOn: day(expiresOn),
      isFavorite: isFavorite,
      photo: photo,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ItemInput &&
      other.name == name &&
      other.description == description &&
      other.quantity == quantity &&
      other.categoryId == categoryId &&
      other.roomName == roomName &&
      other.storageName == storageName &&
      other.purchaseDate == purchaseDate &&
      other.warrantyExpiresOn == warrantyExpiresOn &&
      other.expiresOn == expiresOn &&
      other.isFavorite == isFavorite &&
      other.photo == photo;

  @override
  int get hashCode => Object.hash(
    name,
    description,
    quantity,
    categoryId,
    roomName,
    storageName,
    purchaseDate,
    warrantyExpiresOn,
    expiresOn,
    isFavorite,
    photo,
  );
}
