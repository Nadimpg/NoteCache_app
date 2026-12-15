import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/theme_preference.dart';
import '../repositories/settings_repository.dart';

class SetThemePreference implements UseCase<void, ThemePreference> {
  const SetThemePreference(this._repository);

  final SettingsRepository _repository;

  @override
  Future<Result<void>> call(ThemePreference preference) =>
      _repository.setThemePreference(preference);
}
