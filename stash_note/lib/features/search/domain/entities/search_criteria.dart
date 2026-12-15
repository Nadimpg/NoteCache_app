import '../../../items/domain/entities/item_query.dart';

/// Everything the user can search and filter by on the search screen.
///
/// Immutable with value equality, so an unchanged search can be detected
/// and skipped.
class SearchCriteria {
  const SearchCriteria({
    this._text = '',
    this.category = const AnyCategory(),
    this.roomId,
    this.favoritesOnly = false,
    this.sort = ItemSort.newestFirst,
  });

  final String _text;
  final CategoryFilter category;
  final String? roomId;
  final bool favoritesOnly;
  final ItemSort sort;

  /// Search text without surrounding whitespace.
  String get text => _text.trim();

  /// Whether a category, room or favorites filter is set (text and sort
  /// are not filters).
  bool get hasFilters =>
      category is! AnyCategory || roomId != null || favoritesOnly;

  /// Nothing to search for: no text and no filters.
  bool get isEmpty => text.isEmpty && !hasFilters;

  SearchCriteria withText(String value) => _copy(text: value);

  SearchCriteria withCategory(CategoryFilter value) => _copy(category: value);

  /// [roomId] `null` means any room.
  SearchCriteria withRoom(String? roomId) => SearchCriteria(
    text: text,
    category: category,
    roomId: roomId,
    favoritesOnly: favoritesOnly,
    sort: sort,
  );

  SearchCriteria withFavoritesOnly(bool value) => _copy(favoritesOnly: value);

  SearchCriteria withSort(ItemSort value) => _copy(sort: value);

  /// Removes category, room and favorites filters; keeps text and sort.
  SearchCriteria withoutFilters() => SearchCriteria(text: text, sort: sort);

  SearchCriteria _copy({
    String? text,
    CategoryFilter? category,
    bool? favoritesOnly,
    ItemSort? sort,
  }) => SearchCriteria(
    text: text ?? this.text,
    category: category ?? this.category,
    roomId: roomId,
    favoritesOnly: favoritesOnly ?? this.favoritesOnly,
    sort: sort ?? this.sort,
  );

  @override
  bool operator ==(Object other) =>
      other is SearchCriteria &&
      other.text == text &&
      other.category == category &&
      other.roomId == roomId &&
      other.favoritesOnly == favoritesOnly &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(text, category, roomId, favoritesOnly, sort);

  @override
  String toString() =>
      'SearchCriteria(text: "$text", category: $category, room: $roomId, '
      'favoritesOnly: $favoritesOnly, sort: $sort)';
}
