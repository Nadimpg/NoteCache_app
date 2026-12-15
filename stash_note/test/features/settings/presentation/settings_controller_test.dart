import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/reminders/domain/entities/scheduled_notification.dart';
import 'package:stash_note/features/reminders/domain/usecases/simple_reminder_use_cases.dart';
import 'package:stash_note/features/settings/domain/entities/app_info.dart';
import 'package:stash_note/features/settings/domain/usecases/app_platform_use_cases.dart';
import 'package:stash_note/features/settings/presentation/controllers/about_controller.dart';
import 'package:stash_note/features/settings/presentation/controllers/settings_controller.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/reminder_fakes.dart';

void main() {
  late MockAppPlatformGateway platform;
  late FakeNotificationScheduler scheduler;
  late List<String> messages;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    Get.testMode = true;
    platform = MockAppPlatformGateway();
    scheduler = FakeNotificationScheduler();
    messages = [];
    when(() => platform.appInfo()).thenAnswer(
      (_) async => const Success(AppInfo(version: '1.0.0', buildNumber: 7)),
    );
    when(() => platform.openNotificationSettings())
        .thenAnswer((_) async => const Success(null));
  });
  tearDown(Get.reset);

  Future<SettingsController> create() async {
    final controller = Get.put(
      SettingsController(
        getAppInfo: GetAppInfo(platform),
        getPermission: GetNotificationPermission(scheduler),
        requestPermission: RequestNotificationPermission(scheduler),
        openNotificationSettings: OpenNotificationSettings(platform),
      ),
    );
    controller.messages.listen(messages.add);
    await Future<void>.delayed(Duration.zero);
    return controller;
  }

  test('loads the version and the notification permission', () async {
    scheduler.currentPermission = NotificationPermission.denied;
    final controller = await create();
    expect(controller.versionLabel.value, '1.0.0 (7)');
    expect(
      controller.notificationPermission.value,
      NotificationPermission.denied,
    );
    expect(controller.areNotificationsOff, isTrue);
  });

  test('version shows "Not available" when it can’t be read', () async {
    when(() => platform.appInfo())
        .thenAnswer((_) async => const Err(UnexpectedFailure()));
    final controller = await create();
    expect(controller.versionLabel.value, versionUnavailableLabel);
  });

  test('Allow grants the permission without a message', () async {
    scheduler
      ..currentPermission = NotificationPermission.denied
      ..permissionAfterRequest = NotificationPermission.granted;
    final controller = await create();

    await controller.allowNotifications();
    await Future<void>.delayed(Duration.zero);

    expect(scheduler.requestCount, 1);
    expect(
      controller.notificationPermission.value,
      NotificationPermission.granted,
    );
    expect(controller.areNotificationsOff, isFalse);
    expect(messages, isEmpty);
  });

  test('Allow refused points to Android settings', () async {
    scheduler
      ..currentPermission = NotificationPermission.denied
      ..permissionAfterRequest = NotificationPermission.denied;
    final controller = await create();

    await controller.allowNotifications();
    await Future<void>.delayed(Duration.zero);

    expect(controller.areNotificationsOff, isTrue);
    expect(controller.isRequestingPermission.value, isFalse);
    expect(messages, [notificationsStillOffMessage]);
  });

  test(
    'refreshPermission picks up a change made in Android settings',
    () async {
      scheduler.currentPermission = NotificationPermission.denied;
      final controller = await create();
      scheduler.currentPermission = NotificationPermission.granted;
      await controller.refreshPermission();
      expect(
        controller.notificationPermission.value,
        NotificationPermission.granted,
      );
    },
  );

  test('opens Android notification settings', () async {
    final controller = await create();
    await controller.openNotificationSettings();
    await Future<void>.delayed(Duration.zero);
    verify(() => platform.openNotificationSettings()).called(1);
    expect(messages, isEmpty);
  });

  test('explains when Android settings can’t open', () async {
    when(() => platform.openNotificationSettings()).thenAnswer(
      (_) async => const Err(UnexpectedFailure('Open it yourself.')),
    );
    final controller = await create();
    await controller.openNotificationSettings();
    await Future<void>.delayed(Duration.zero);
    expect(messages, ['Open it yourself.']);
  });

  group('AboutController', () {
    test('shows the version', () async {
      final controller = Get.put(
        AboutController(getAppInfo: GetAppInfo(platform)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.versionLabel.value, '1.0.0 (7)');
    });

    test('shows "Not available" when the version can’t be read', () async {
      when(() => platform.appInfo())
          .thenAnswer((_) async => const Err(UnexpectedFailure()));
      final controller = Get.put(
        AboutController(getAppInfo: GetAppInfo(platform)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.versionLabel.value, versionUnavailableLabel);
    });
  });
}
