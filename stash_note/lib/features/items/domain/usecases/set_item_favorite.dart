import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/item_repository.dart';

class SetItemFavoriteParams {
  const SetItemFavoriteParams(this.id, {required this.isFavorite});

  final String id;
  final bool isFavorite;
}

class SetItemFavorite implements UseCase<void, SetItemFavoriteParams> {
  const SetItemFavorite(this._repository);

  final ItemRepository _repository;

  @override
  Future<Result<void>> call(SetItemFavoriteParams params) =>
      _repository.setFavorite(params.id, isFavorite: params.isFavorite);
}
