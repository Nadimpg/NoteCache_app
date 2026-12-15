import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/item.dart';
import '../repositories/item_repository.dart';

class GetItem implements UseCase<Item, String> {
  const GetItem(this._repository);

  final ItemRepository _repository;

  @override
  Future<Result<Item>> call(String id) => _repository.getItem(id);
}
