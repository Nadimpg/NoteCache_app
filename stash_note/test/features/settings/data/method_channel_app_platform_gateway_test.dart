import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/features/settings/data/services/method_channel_app_platform_gateway.dart';
import 'package:stash_note/features/settings/domain/entities/app_info.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannelAppPlatformGateway.defaultChannel;
  late List<String> calls;

  void answer(Object? Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          return handler(call);
        });
  }

  setUp(() => calls = []);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  MethodChannelAppPlatformGateway gateway() =>
      MethodChannelAppPlatformGateway(const LoggerService());

  group('appInfo', () {
    test('reads the version from the platform, once', () async {
      answer((_) => {'versionName': '1.2.3', 'buildNumber': 45});
      final g = gateway();

      final first = await g.appInfo();
      final second = await g.appInfo();

      const expected = AppInfo(version: '1.2.3', buildNumber: 45);
      expect((first as Success<AppInfo>).value, expected);
      expect((second as Success<AppInfo>).value, expected);
      expect(expected.label, '1.2.3 (45)');
      expect(calls, ['getAppInfo'], reason: 'cached after the first read');
    });

    test('malformed answer is a failure', () async {
      answer((_) => {'versionName': null, 'buildNumber': 1});
      final result = await gateway().appInfo();
      expect(
        (result as Err).failure,
        isA<UnexpectedFailure>().having(
          (f) => f.message,
          'message',
          MethodChannelAppPlatformGateway.versionUnavailableMessage,
        ),
      );
    });

    test('platform error is a failure, not a throw', () async {
      answer((_) => throw PlatformException(code: 'boom'));
      expect(await gateway().appInfo(), isA<Err<AppInfo>>());
    });

    test('a failure is retried next time', () async {
      var fail = true;
      answer((_) {
        if (fail) throw PlatformException(code: 'boom');
        return {'versionName': '1.0.0', 'buildNumber': 1};
      });
      final g = gateway();
      expect(await g.appInfo(), isA<Err<AppInfo>>());
      fail = false;
      expect(await g.appInfo(), isA<Success<AppInfo>>());
    });
  });

  group('openNotificationSettings', () {
    test('succeeds when the platform opened a page', () async {
      answer((_) => true);
      expect(await gateway().openNotificationSettings(), isA<Success<void>>());
      expect(calls, ['openNotificationSettings']);
    });

    test('fails with a helpful message when nothing could open', () async {
      answer((_) => false);
      final result = await gateway().openNotificationSettings();
      expect(
        (result as Err).failure.message,
        MethodChannelAppPlatformGateway.settingsUnavailableMessage,
      );
    });

    test('missing native handler is a failure, not a throw', () async {
      // No handler registered → MissingPluginException.
      expect(await gateway().openNotificationSettings(), isA<Err<void>>());
    });
  });
}
