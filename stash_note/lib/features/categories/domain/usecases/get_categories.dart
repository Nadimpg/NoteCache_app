import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/category.dart';
import '../repositories/category_repository.dart';

class GetCategories implements UseCase<List<Category>, NoParams> {
  const GetCategories(this._repository);

  final CategoryRepository _repository;

  @override
  Future<Result<List<Category>>> call([NoParams _ = const NoParams()]) =>
      _repository.getCategories();
}
