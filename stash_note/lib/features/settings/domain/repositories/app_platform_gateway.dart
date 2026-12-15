import '../../../../core/error/result.dart';
import '../entities/app_info.dart';

/// What the app needs from the operating system for Settings. Never
/// throws: failures come back as `Err`.
abstract interface class AppPlatformGateway {
  /// The installed version.
  Future<Result<AppInfo>> appInfo();

  /// Opens Android's notification settings for this app.
  Future<Result<void>> openNotificationSettings();
}
