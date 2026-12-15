import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_spacing.dart';
import '../features/settings/presentation/controllers/theme_controller.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

class StashNoteApp extends StatelessWidget {
  const StashNoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'StashNote',
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoutes.shell,
      getPages: AppPages.pages,
      defaultTransition: Transition.fadeIn,
      transitionDuration: AppMotion.medium,
      builder: (context, child) => _MaterialUiScope(child: child!),
    );
  }
}

/// GetMaterialApp builds a legacy `MaterialApp`; material_ui widgets need
/// their own theme, localizations and ScaffoldMessenger. Provided here
/// (see CLAUDE.md §6). The theme follows the user's Appearance setting.
class _MaterialUiScope extends StatelessWidget {
  const _MaterialUiScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();
    final platformBrightness = MediaQuery.platformBrightnessOf(context);

    return Localizations.override(
      context: context,
      delegates: GlobalMaterialLocalizations.delegates,
      child: Obx(
        () => AnimatedTheme(
          data: themeController.themeFor(platformBrightness),
          duration: AppMotion.medium,
          child: ScaffoldMessenger(child: child),
        ),
      ),
    );
  }
}
