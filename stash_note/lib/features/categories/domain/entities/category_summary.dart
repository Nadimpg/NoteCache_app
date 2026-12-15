/// How many (non-archived) items belong to a category.
///
/// [categoryId] and [name] are `null` for items without a category.
class CategorySummary {
  const CategorySummary({
    required this.categoryId,
    required this.name,
    required this.iconKey,
    required this.itemCount,
  });

  final String? categoryId;
  final String? name;
  final String? iconKey;
  final int itemCount;

  bool get isUncategorized => categoryId == null;

  @override
  bool operator ==(Object other) =>
      other is CategorySummary &&
      other.categoryId == categoryId &&
      other.name == name &&
      other.iconKey == iconKey &&
      other.itemCount == itemCount;

  @override
  int get hashCode => Object.hash(categoryId, name, iconKey, itemCount);
}
