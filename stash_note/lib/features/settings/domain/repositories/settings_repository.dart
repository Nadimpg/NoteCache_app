import '../../../../core/error/result.dart';
import '../entities/theme_preference.dart';

abstract interface class SettingsRepository {
  Future<Result<ThemePreference>> getThemePreference();

  Future<Result<void>> setThemePreference(ThemePreference preference);
}
