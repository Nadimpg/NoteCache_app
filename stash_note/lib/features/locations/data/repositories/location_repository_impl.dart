import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/logger_service.dart';
import '../../domain/entities/room.dart';
import '../../domain/repositories/location_repository.dart';
import '../datasources/location_local_data_source.dart';

class LocationRepositoryImpl implements LocationRepository {
  const LocationRepositoryImpl(this._source, this._logger);

  final LocationLocalDataSource _source;
  final LoggerService _logger;

  @override
  Future<Result<List<Room>>> getRooms() =>
      guard(_source.getRooms, logger: _logger);
}
