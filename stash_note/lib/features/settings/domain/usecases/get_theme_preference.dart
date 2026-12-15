import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/theme_preference.dart';
import '../repositories/settings_repository.dart';

class GetThemePreference implements UseCase<ThemePreference, NoParams> {
  const GetThemePreference(this._repository);

  final SettingsRepository _repository;

  @override
  Future<Result<ThemePreference>> call([NoParams _ = const NoParams()]) =>
      _repository.getThemePreference();
}
