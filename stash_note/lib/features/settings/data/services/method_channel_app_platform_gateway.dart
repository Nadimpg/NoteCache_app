import 'package:flutter/services.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/logger_service.dart';
import '../../domain/entities/app_info.dart';
import '../../domain/repositories/app_platform_gateway.dart';

/// Talks to `MainActivity.kt` over a method channel. No plugin needed.
class MethodChannelAppPlatformGateway implements AppPlatformGateway {
  MethodChannelAppPlatformGateway(
    this._logger, {
    this._channel = defaultChannel,
  });

  static const defaultChannel = MethodChannel('com.personal.notecache/app');

  static const versionUnavailableMessage = 'The app version couldn’t be read.';
  static const settingsUnavailableMessage =
      'Couldn’t open Android settings. Open Settings › Apps › StashNote › '
      'Notifications instead.';

  final LoggerService _logger;
  final MethodChannel _channel;

  /// The version can't change while the app runs.
  AppInfo? _cached;

  @override
  Future<Result<AppInfo>> appInfo() async {
    if (_cached case final cached?) return Success(cached);
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('getAppInfo');
      final version = map?['versionName'];
      final build = map?['buildNumber'];
      if (version is! String || version.isEmpty || build is! int) {
        _logger.warning('Unexpected app info: $map');
        return const Err(UnexpectedFailure(versionUnavailableMessage));
      }
      return Success(_cached = AppInfo(version: version, buildNumber: build));
    } on Object catch (e, s) {
      _logger.error('Reading app info failed', e, s);
      return const Err(UnexpectedFailure(versionUnavailableMessage));
    }
  }

  @override
  Future<Result<void>> openNotificationSettings() async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openNotificationSettings',
      );
      if (opened == true) return const Success(null);
      return const Err(UnexpectedFailure(settingsUnavailableMessage));
    } on Object catch (e, s) {
      _logger.error('Opening notification settings failed', e, s);
      return const Err(UnexpectedFailure(settingsUnavailableMessage));
    }
  }
}
