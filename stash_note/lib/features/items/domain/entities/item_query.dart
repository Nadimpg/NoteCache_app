/// Sort orders for item lists.
enum ItemSort { newestFirst, nameAscending }

/// Which category an item list is limited to.
sealed class CategoryFilter {
  const CategoryFilter();
}

/// No category restriction.
final class AnyCategory extends CategoryFilter {
  const AnyCategory();

  @override
  bool operator ==(Object other) => other is AnyCategory;

  @override
  int get hashCode => (AnyCategory).hashCode;
}

/// Only items in the category with [id].
final class InCategory extends CategoryFilter {
  const InCategory(this.id);

  final String id;

  @override
  bool operator ==(Object other) => other is InCategory && other.id == id;

  @override
  int get hashCode => Object.hash(InCategory, id);
}

/// Only items without a category.
final class NoCategory extends CategoryFilter {
  const NoCategory();

  @override
  bool operator ==(Object other) => other is NoCategory;

  @override
  int get hashCode => (NoCategory).hashCode;
}

/// Filters for listing items. Archived items are always excluded.
class ItemQuery {
  const ItemQuery({
    this.favoritesOnly = false,
    this.searchText,
    this.category = const AnyCategory(),
    this.roomId,
    this.sort = ItemSort.newestFirst,
    this.limit,
  });

  final bool favoritesOnly;

  /// Matches name, description, room or storage spot, case-insensitively.
  /// Blank means no filter.
  final String? searchText;
  final CategoryFilter category;

  /// Only items stored in this room, directly or in one of its storage
  /// spots.
  final String? roomId;
  final ItemSort sort;
  final int? limit;

  @override
  bool operator ==(Object other) =>
      other is ItemQuery &&
      other.favoritesOnly == favoritesOnly &&
      other.searchText == searchText &&
      other.category == category &&
      other.roomId == roomId &&
      other.sort == sort &&
      other.limit == limit;

  @override
  int get hashCode =>
      Object.hash(favoritesOnly, searchText, category, roomId, sort, limit);
}
