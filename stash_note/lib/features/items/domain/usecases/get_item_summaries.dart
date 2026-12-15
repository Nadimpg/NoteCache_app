import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/item_query.dart';
import '../entities/item_summary.dart';
import '../repositories/item_repository.dart';

class GetItemSummaries implements UseCase<List<ItemSummary>, ItemQuery> {
  const GetItemSummaries(this._repository);

  final ItemRepository _repository;

  @override
  Future<Result<List<ItemSummary>>> call(ItemQuery query) =>
      _repository.getItemSummaries(query);
}
