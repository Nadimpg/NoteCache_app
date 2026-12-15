import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/theme/app_theme.dart';
import 'package:stash_note/features/settings/domain/entities/theme_preference.dart';
import 'package:stash_note/features/settings/domain/usecases/get_theme_preference.dart';
import 'package:stash_note/features/settings/domain/usecases/set_theme_preference.dart';
import 'package:stash_note/features/settings/presentation/controllers/theme_controller.dart';

import '../../../helpers/shell_fixture.dart';

void main() {
  late MockSettingsRepository repo;
  late ThemeController controller;
  late List<String> messages;

  setUpAll(() => registerFallbackValue(ThemePreference.system));

  setUp(() {
    Get.testMode = true;
    repo = MockSettingsRepository();
    when(() => repo.setThemePreference(any()))
        .thenAnswer((_) async => const Success(null));
    controller = Get.put(
      ThemeController(
        getThemePreference: GetThemePreference(repo),
        setThemePreference: SetThemePreference(repo),
      ),
    );
    messages = [];
    controller.messages.listen(messages.add);
  });
  tearDown(Get.reset);

  test('load applies the saved preference', () async {
    when(() => repo.getThemePreference())
        .thenAnswer((_) async => const Success(ThemePreference.dark));
    await controller.load();
    expect(controller.preference.value, ThemePreference.dark);
  });

  test('load keeps System when reading fails', () async {
    when(() => repo.getThemePreference())
        .thenAnswer((_) async => const Err(DatabaseFailure()));
    await controller.load();
    expect(controller.preference.value, ThemePreference.system);
  });

  test('select switches at once and saves the choice', () async {
    await controller.select(ThemePreference.light);
    expect(controller.preference.value, ThemePreference.light);
    verify(() => repo.setThemePreference(ThemePreference.light)).called(1);
  });

  test('selecting the current choice does not save again', () async {
    await controller.select(ThemePreference.system);
    verifyNever(() => repo.setThemePreference(any()));
  });

  test('a failed save reverts the choice and tells the user', () async {
    when(() => repo.setThemePreference(any()))
        .thenAnswer((_) async => const Err(DatabaseFailure()));
    await controller.select(ThemePreference.dark);
    await Future<void>.delayed(Duration.zero);
    expect(controller.preference.value, ThemePreference.system);
    expect(messages, [const DatabaseFailure().message]);
  });

  group('themeFor', () {
    test('System follows the phone', () {
      expect(controller.themeFor(Brightness.dark), AppTheme.dark);
      expect(controller.themeFor(Brightness.light), AppTheme.light);
    });

    test('Light and Dark ignore the phone', () async {
      await controller.select(ThemePreference.light);
      expect(controller.themeFor(Brightness.dark), AppTheme.light);
      await controller.select(ThemePreference.dark);
      expect(controller.themeFor(Brightness.light), AppTheme.dark);
    });
  });
}
