import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/logger_service.dart';
import '../../domain/entities/theme_preference.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_local_data_source.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._source, this._logger);

  final SettingsLocalDataSource _source;
  final LoggerService _logger;

  @override
  Future<Result<ThemePreference>> getThemePreference() => guard(() async {
    final stored = await _source.read(SettingsLocalDataSource.themeModeKey);
    return ThemePreference.values.asNameMap()[stored] ?? ThemePreference.system;
  }, logger: _logger);

  @override
  Future<Result<void>> setThemePreference(ThemePreference preference) => guard(
    () => _source.write(SettingsLocalDataSource.themeModeKey, preference.name),
    logger: _logger,
  );
}
