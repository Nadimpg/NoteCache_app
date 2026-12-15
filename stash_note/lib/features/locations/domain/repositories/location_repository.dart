import '../../../../core/error/result.dart';
import '../entities/room.dart';

abstract interface class LocationRepository {
  /// Rooms A–Z, each with its storage spots A–Z.
  Future<Result<List<Room>>> getRooms();
}
