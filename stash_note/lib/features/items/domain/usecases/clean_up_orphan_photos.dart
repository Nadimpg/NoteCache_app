import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/item_repository.dart';

/// Removes leftover photo files (e.g. after a crash mid-save). Run at
/// startup.
class CleanUpOrphanPhotos implements UseCase<int, NoParams> {
  const CleanUpOrphanPhotos(this._repository);

  final ItemRepository _repository;

  @override
  Future<Result<int>> call([NoParams _ = const NoParams()]) =>
      _repository.cleanUpOrphanPhotos();
}
