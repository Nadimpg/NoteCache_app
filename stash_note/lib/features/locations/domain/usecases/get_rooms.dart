import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/room.dart';
import '../repositories/location_repository.dart';

class GetRooms implements UseCase<List<Room>, NoParams> {
  const GetRooms(this._repository);

  final LocationRepository _repository;

  @override
  Future<Result<List<Room>>> call([NoParams _ = const NoParams()]) =>
      _repository.getRooms();
}
