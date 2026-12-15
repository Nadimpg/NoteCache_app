import '../../../../core/error/failures.dart';
import '../../../../core/utils/validators.dart';
import '../entities/item_input.dart';

/// Field names used in [ValidationFailure.field] for items.
abstract final class ItemFields {
  static const name = 'name';
  static const description = 'description';
  static const quantity = 'quantity';
  static const category = 'category';
  static const room = 'room';
  static const storage = 'storage';
  static const purchaseDate = 'purchaseDate';
  static const warrantyExpiresOn = 'warrantyExpiresOn';
}

/// Every rule [input] breaks, keyed by field (empty when valid). [today]
/// is the current calendar date.
Map<String, String> validateItemInput(ItemInput input, DateTime today) {
  return {
    ItemFields.name: ?Validators.name(input.name),
    ItemFields.category: ?(input.categoryId == null
        ? 'Choose a category'
        : null),
    ItemFields.room: ?Validators.requiredName(
      input.roomName,
      'Enter the room it’s in',
    ),
    ItemFields.storage: ?Validators.optionalName(input.storageName),
    ItemFields.description: ?Validators.description(input.description),
    ItemFields.quantity: ?Validators.quantity(input.quantity),
    ItemFields.purchaseDate: ?Validators.purchaseDate(
      input.purchaseDate,
      today,
    ),
    ItemFields.warrantyExpiresOn: ?Validators.warrantyExpiry(
      input.warrantyExpiresOn,
      input.purchaseDate,
    ),
  };
}

/// The first broken rule as a [ValidationFailure], or `null` when valid.
ValidationFailure? firstItemInputFailure(ItemInput input, DateTime today) {
  final errors = validateItemInput(input, today);
  if (errors.isEmpty) return null;
  final MapEntry(:key, :value) = errors.entries.first;
  return ValidationFailure(key, value);
}
