import 'package:get/get.dart';

import '../../core/state/route_tag.dart';
import '../../features/backup/presentation/bindings/backup_binding.dart';
import '../../features/backup/presentation/pages/backup_page.dart';
import '../../features/items/presentation/bindings/item_form_binding.dart';
import '../../features/items/presentation/pages/item_form_page.dart';
import '../../features/reminders/presentation/bindings/reminder_form_binding.dart';
import '../../features/reminders/presentation/bindings/reminders_binding.dart';
import '../../features/reminders/presentation/pages/reminder_form_page.dart';
import '../../features/reminders/presentation/pages/reminders_page.dart';
import '../../features/search/presentation/bindings/search_binding.dart';
import '../../features/search/presentation/pages/search_page.dart';
import '../../features/settings/presentation/bindings/about_binding.dart';
import '../../features/settings/presentation/pages/about_page.dart';
import '../../features/settings/presentation/pages/privacy_policy_page.dart';
import '../../features/shell/presentation/bindings/shell_binding.dart';
import '../../features/shell/presentation/pages/shell_page.dart';
import 'app_routes.dart';

abstract final class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage(
      name: AppRoutes.shell,
      page: () => const ShellPage(),
      binding: ShellBinding(),
    ),
    GetPage(
      name: AppRoutes.itemForm,
      page: () => ItemFormPage(tag: RouteTag.take()),
      binding: ItemFormBinding(),
      fullscreenDialog: true,
    ),
    GetPage(
      name: AppRoutes.search,
      page: () => const SearchPage(),
      binding: SearchBinding(),
    ),
    GetPage(
      name: AppRoutes.reminders,
      page: () => const RemindersPage(),
      binding: RemindersBinding(),
    ),
    GetPage(
      name: AppRoutes.reminderForm,
      page: () => ReminderFormPage(tag: RouteTag.take()),
      binding: ReminderFormBinding(),
      fullscreenDialog: true,
    ),
    GetPage(
      name: AppRoutes.backup,
      page: () => const BackupPage(),
      binding: BackupBinding(),
    ),
    GetPage(
      name: AppRoutes.about,
      page: () => const AboutPage(),
      binding: AboutBinding(),
    ),
    GetPage(
      name: AppRoutes.privacyPolicy,
      page: () => const PrivacyPolicyPage(),
    ),
  ];
}
