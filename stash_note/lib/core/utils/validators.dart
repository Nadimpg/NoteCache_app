/// Shared input rules. Use cases enforce them; form fields reuse them for
/// instant feedback, so each rule is defined once. Each method returns a
/// user-facing message, or `null` when the input is valid.
abstract final class Validators {
  static const int nameMaxLength = 80;
  static const int descriptionMaxLength = 1000;
  static const int maxQuantity = 99999;

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a name';
    if (text.length > nameMaxLength) {
      return 'Use $nameMaxLength characters or fewer';
    }
    return null;
  }

  static String? description(String? value) {
    if ((value?.trim().length ?? 0) > descriptionMaxLength) {
      return 'Use $descriptionMaxLength characters or fewer';
    }
    return null;
  }

  /// Validates a quantity typed as text.
  static String? quantityText(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a quantity';
    final parsed = int.tryParse(text);
    if (parsed == null) return 'Enter a whole number';
    return quantity(parsed);
  }

  static String? quantity(int value) {
    if (value < 0) return 'Quantity can’t be negative';
    if (value > maxQuantity) return 'Quantity is too large';
    return null;
  }

  /// Optional short text (e.g. a storage spot): may be blank.
  static String? optionalName(String? value) {
    if ((value?.trim().length ?? 0) > nameMaxLength) {
      return 'Use $nameMaxLength characters or fewer';
    }
    return null;
  }

  /// A required name with a custom "missing" message.
  static String? requiredName(String? value, String missingMessage) {
    if ((value?.trim() ?? '').isEmpty) return missingMessage;
    return optionalName(value);
  }

  /// A purchase date can't be in the future. Both are calendar dates.
  static String? purchaseDate(DateTime? value, DateTime today) {
    if (value == null) return null;
    if (value.isAfter(today)) return 'Purchase date can’t be in the future';
    return null;
  }

  /// A warranty can't end before the item was bought.
  static String? warrantyExpiry(DateTime? warranty, DateTime? purchase) {
    if (warranty == null || purchase == null) return null;
    if (warranty.isBefore(purchase)) {
      return 'Warranty can’t end before the purchase date';
    }
    return null;
  }
}
