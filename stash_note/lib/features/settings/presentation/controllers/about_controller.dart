import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/app_info.dart';
import '../../domain/usecases/app_platform_use_cases.dart';
import 'settings_controller.dart';

/// The About StashNote screen.
class AboutController extends GetxController {
  AboutController({required this._getAppInfo});

  final GetAppInfo _getAppInfo;

  /// `null` while loading.
  final versionLabel = RxnString();

  @override
  void onInit() {
    super.onInit();
    unawaited(load());
  }

  Future<void> load() async {
    versionLabel.value = switch (await _getAppInfo()) {
      Success<AppInfo>(:final value) => value.label,
      Err() => versionUnavailableLabel,
    };
  }
}
