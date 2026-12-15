import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/item_repository.dart';

class DeleteItem implements UseCase<void, String> {
  const DeleteItem(this._repository);

  final ItemRepository _repository;

  @override
  Future<Result<void>> call(String id) => _repository.deleteItem(id);
}
