import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/result.dart';
import '../../../../core/state/ui_message_mixin.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/theme_preference.dart';
import '../../domain/usecases/get_theme_preference.dart';
import '../../domain/usecases/set_theme_preference.dart';

/// App-lifetime controller for the appearance setting.
class ThemeController extends GetxController with UiMessageMixin {
  ThemeController({
    required GetThemePreference getThemePreference,
    required SetThemePreference setThemePreference,
  }) : _get = getThemePreference,
       _set = setThemePreference;

  final GetThemePreference _get;
  final SetThemePreference _set;

  final preference = ThemePreference.system.obs;

  /// Loads the saved preference. Called before the first frame so the app
  /// never flashes the wrong theme.
  Future<void> load() async {
    if (await _get() case Success(:final value)) preference.value = value;
  }

  Future<void> select(ThemePreference value) async {
    final previous = preference.value;
    if (value == previous) return;
    preference.value = value;
    if (await _set(value) case Err(:final failure)) {
      preference.value = previous;
      showMessage(failure.message);
    }
  }

  ThemeData themeFor(Brightness platformBrightness) {
    final isDark = switch (preference.value) {
      ThemePreference.system => platformBrightness == Brightness.dark,
      ThemePreference.light => false,
      ThemePreference.dark => true,
    };
    return isDark ? AppTheme.dark : AppTheme.light;
  }
}
