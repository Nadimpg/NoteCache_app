import '../../../../core/error/result.dart';
import '../entities/app_info.dart';
import '../repositories/app_platform_gateway.dart';

class GetAppInfo {
  const GetAppInfo(this._platform);

  final AppPlatformGateway _platform;

  Future<Result<AppInfo>> call() => _platform.appInfo();
}

class OpenNotificationSettings {
  const OpenNotificationSettings(this._platform);

  final AppPlatformGateway _platform;

  Future<Result<void>> call() => _platform.openNotificationSettings();
}
