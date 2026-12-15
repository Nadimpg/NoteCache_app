import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/app/routes/app_routes.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/theme/app_theme.dart';
import 'package:stash_note/features/reminders/domain/entities/scheduled_notification.dart';
import 'package:stash_note/features/settings/domain/entities/app_info.dart';
import 'package:stash_note/features/settings/domain/entities/theme_preference.dart';
import 'package:stash_note/features/settings/domain/repositories/app_platform_gateway.dart';
import 'package:stash_note/features/settings/domain/usecases/app_platform_use_cases.dart';
import 'package:stash_note/features/reminders/domain/usecases/simple_reminder_use_cases.dart';
import 'package:stash_note/features/settings/domain/usecases/get_theme_preference.dart';
import 'package:stash_note/features/settings/domain/usecases/set_theme_preference.dart';
import 'package:stash_note/features/settings/presentation/bindings/about_binding.dart';
import 'package:stash_note/features/settings/presentation/content/privacy_policy.dart';
import 'package:stash_note/features/settings/presentation/controllers/settings_controller.dart';
import 'package:stash_note/features/settings/presentation/controllers/theme_controller.dart';
import 'package:stash_note/features/settings/presentation/pages/about_page.dart';
import 'package:stash_note/features/settings/presentation/pages/privacy_policy_page.dart';
import 'package:stash_note/features/settings/presentation/pages/settings_page.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/reminder_fakes.dart';
import '../../../helpers/shell_fixture.dart';

/// Stand-in for screens owned by other features.
class _Stub extends StatelessWidget {
  const _Stub(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text(label));
}

void main() {
  late MockSettingsRepository settings;
  late MockAppPlatformGateway platform;
  late FakeNotificationScheduler scheduler;
  late ThemeController theme;

  setUpAll(() => registerFallbackValue(ThemePreference.system));

  setUp(() {
    Get.testMode = true;
    settings = MockSettingsRepository();
    platform = MockAppPlatformGateway();
    scheduler = FakeNotificationScheduler();
    when(() => settings.setThemePreference(any()))
        .thenAnswer((_) async => const Success(null));
    when(() => platform.appInfo()).thenAnswer(
      (_) async => const Success(AppInfo(version: '1.0.0', buildNumber: 3)),
    );
    when(() => platform.openNotificationSettings())
        .thenAnswer((_) async => const Success(null));
  });
  tearDown(Get.reset);

  Future<void> pumpSettings(WidgetTester t) async {
    t.view.physicalSize = const Size(420, 2200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    Get.put<AppPlatformGateway>(platform);
    theme = Get.put(
      ThemeController(
        getThemePreference: GetThemePreference(settings),
        setThemePreference: SetThemePreference(settings),
      ),
    );
    Get.put(
      SettingsController(
        getAppInfo: GetAppInfo(platform),
        getPermission: GetNotificationPermission(scheduler),
        requestPermission: RequestNotificationPermission(scheduler),
        openNotificationSettings: OpenNotificationSettings(platform),
      ),
    );

    // Same material_ui scope as StashNoteApp (CLAUDE.md §6).
    await t.pumpWidget(
      GetMaterialApp(
        home: const SettingsPage(),
        getPages: [
          GetPage(
            name: AppRoutes.about,
            page: () => const AboutPage(),
            binding: AboutBinding(),
          ),
          GetPage(
            name: AppRoutes.privacyPolicy,
            page: () => const PrivacyPolicyPage(),
          ),
          GetPage(
            name: AppRoutes.reminders,
            page: () => const _Stub('Reminders screen'),
          ),
          GetPage(
            name: AppRoutes.backup,
            page: () => const _Stub('Backup screen'),
          ),
        ],
        builder: (context, child) => Localizations.override(
          context: context,
          delegates: GlobalMaterialLocalizations.delegates,
          child: Theme(
            data: AppTheme.light,
            child: ScaffoldMessenger(child: child!),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('shows every section, the version and notification status', (
    t,
  ) async {
    await pumpSettings(t);

    for (final text in [
      'Appearance',
      'Light',
      'Dark',
      'System',
      'Follows your phone’s setting.',
      'Notifications',
      'On — reminders can alert you',
      'Reminders',
      'Android notification settings',
      'Your data',
      'Backup & restore',
      'About',
      'About StashNote',
      'Privacy policy',
      'Open-source licenses',
      'App version',
      '1.0.0 (3)',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.text('Allow'), findsNothing, reason: 'already allowed');
  });

  testWidgets('theme buttons switch and save the theme', (t) async {
    await pumpSettings(t);

    await t.tap(find.text('Dark'));
    await t.pumpAndSettle();
    expect(theme.preference.value, ThemePreference.dark);
    expect(find.text('Always dark.'), findsOneWidget);

    await t.tap(find.text('Light'));
    await t.pumpAndSettle();
    expect(theme.preference.value, ThemePreference.light);

    await t.tap(find.text('System'));
    await t.pumpAndSettle();
    expect(theme.preference.value, ThemePreference.system);

    verifyInOrder([
      () => settings.setThemePreference(ThemePreference.dark),
      () => settings.setThemePreference(ThemePreference.light),
      () => settings.setThemePreference(ThemePreference.system),
    ]);
  });

  testWidgets('a failed theme save shows a message', (t) async {
    when(() => settings.setThemePreference(any()))
        .thenAnswer((_) async => const Err(DatabaseFailure()));
    await pumpSettings(t);

    await t.tap(find.text('Dark'));
    await t.pumpAndSettle();

    expect(find.text(const DatabaseFailure().message), findsOneWidget);
    expect(theme.preference.value, ThemePreference.system);
  });

  testWidgets('Allow asks for notifications; refusal explains what to do', (
    t,
  ) async {
    scheduler
      ..currentPermission = NotificationPermission.denied
      ..permissionAfterRequest = NotificationPermission.denied;
    await pumpSettings(t);
    expect(find.text('Off — reminders can’t alert you'), findsOneWidget);

    await t.tap(find.text('Allow'));
    await t.pumpAndSettle();
    expect(scheduler.requestCount, 1);
    expect(find.text(notificationsStillOffMessage), findsOneWidget);

    scheduler.permissionAfterRequest = NotificationPermission.granted;
    await t.tap(find.text('Allow'));
    await t.pumpAndSettle();
    expect(find.text('On — reminders can alert you'), findsOneWidget);
    expect(find.text('Allow'), findsNothing);
  });

  testWidgets('Android notification settings opens the system page', (t) async {
    await pumpSettings(t);
    await t.tap(find.text('Android notification settings'));
    await t.pumpAndSettle();
    verify(() => platform.openNotificationSettings()).called(1);
  });

  testWidgets('Reminders and Backup & restore open their screens', (t) async {
    await pumpSettings(t);

    await t.tap(find.text('Reminders'));
    await t.pumpAndSettle();
    expect(find.text('Reminders screen'), findsOneWidget);
    Get.back<void>();
    await t.pumpAndSettle();

    await t.tap(find.text('Backup & restore'));
    await t.pumpAndSettle();
    expect(find.text('Backup screen'), findsOneWidget);
  });

  testWidgets('Privacy policy opens the bundled policy', (t) async {
    await pumpSettings(t);
    await t.tap(find.text('Privacy policy'));
    await t.pumpAndSettle();

    expect(find.byType(PrivacyPolicyPage), findsOneWidget);
    expect(find.text('Last updated $privacyPolicyUpdated'), findsOneWidget);
    expect(find.text(privacyPolicySections.first.title), findsOneWidget);
  });

  testWidgets('Open-source licenses opens the license page', (t) async {
    await pumpSettings(t);
    await t.tap(find.text('Open-source licenses'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('About StashNote shows the version and links onward', (t) async {
    await pumpSettings(t);
    await t.tap(find.text('About StashNote'));
    await t.pumpAndSettle();

    expect(find.byType(AboutPage), findsOneWidget);
    expect(find.text('Version 1.0.0 (3)'), findsOneWidget);
    expect(find.text('Your data stays on this device'), findsOneWidget);

    await t.tap(find.text('Privacy policy'));
    await t.pumpAndSettle();
    expect(find.byType(PrivacyPolicyPage), findsOneWidget);
    Get.back<void>();
    await t.pumpAndSettle();

    await t.tap(find.text('Open-source licenses'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
