import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../items/domain/entities/item_query.dart';
import '../../../items/domain/entities/item_summary.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../entities/search_criteria.dart';

/// Finds items matching the text (name, description, room or storage
/// spot) and filters. Empty criteria return an empty list without
/// querying the database.
class SearchItems implements UseCase<List<ItemSummary>, SearchCriteria> {
  const SearchItems(this._repository);

  final ItemRepository _repository;

  static const int maxResults = 200;

  @override
  Future<Result<List<ItemSummary>>> call(SearchCriteria criteria) async {
    if (criteria.isEmpty) return const Success([]);
    return _repository.getItemSummaries(
      ItemQuery(
        searchText: criteria.text.isEmpty ? null : criteria.text,
        category: criteria.category,
        roomId: criteria.roomId,
        favoritesOnly: criteria.favoritesOnly,
        sort: criteria.sort,
        limit: maxResults,
      ),
    );
  }
}
