import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/ui_message_listener.dart';
import '../../../reminders/domain/entities/scheduled_notification.dart';
import '../../domain/entities/theme_preference.dart';
import '../controllers/settings_controller.dart';
import '../controllers/theme_controller.dart';
import '../widgets/app_licenses.dart';

class SettingsPage extends GetView<SettingsController> {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);

    return UiMessageListener(
      messages: Get.find<ThemeController>().messages,
      child: UiMessageListener(
        messages: controller.messages,
        child: Scaffold(
          appBar: const CustomAppBar(title: 'Settings'),
          body: ResponsiveContent(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                padding,
                AppSpacing.sm,
                padding,
                AppSpacing.xxl,
              ),
              children: const [
                SectionHeader(title: 'Appearance'),
                _ThemeCard(),
                SizedBox(height: AppSpacing.xl),
                SectionHeader(title: 'Notifications'),
                _NotificationsCard(),
                SizedBox(height: AppSpacing.xl),
                SectionHeader(title: 'Your data'),
                _DataCard(),
                SizedBox(height: AppSpacing.xl),
                SectionHeader(title: 'About'),
                _AboutCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends GetView<ThemeController> {
  const _ThemeCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Theme', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppSpacing.md),
            Obx(
              () => SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemePreference>(
                  segments: const [
                    ButtonSegment(
                      value: ThemePreference.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode_outlined),
                    ),
                    ButtonSegment(
                      value: ThemePreference.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode_outlined),
                    ),
                    ButtonSegment(
                      value: ThemePreference.system,
                      label: Text('System'),
                      icon: Icon(Icons.brightness_auto_outlined),
                    ),
                  ],
                  selected: {controller.preference.value},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => controller.select(s.single),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Obx(
              () => Text(
                switch (controller.preference.value) {
                  ThemePreference.system => 'Follows your phone’s setting.',
                  ThemePreference.light => 'Always light.',
                  ThemePreference.dark => 'Always dark.',
                },
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationsCard extends GetView<SettingsController> {
  const _NotificationsCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          Obx(() {
            final permission = controller.notificationPermission.value;
            return ListTile(
              leading: Icon(
                permission == NotificationPermission.denied
                    ? Icons.notifications_off_outlined
                    : Icons.notifications_active_outlined,
              ),
              title: const Text('Notifications'),
              subtitle: Text(switch (permission) {
                null => 'Checking…',
                NotificationPermission.granted =>
                  'On — reminders can alert you',
                NotificationPermission.denied =>
                  'Off — reminders can’t alert you',
              }),
              trailing: controller.areNotificationsOff
                  ? FilledButton.tonal(
                      onPressed: controller.isRequestingPermission.value
                          ? null
                          : controller.allowNotifications,
                      child: const Text('Allow'),
                    )
                  : null,
            );
          }),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.alarm_outlined),
            title: const Text('Reminders'),
            subtitle: const Text('Warranty, expiry and your own reminders'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Get.toNamed<void>(AppRoutes.reminders),
          ),
          ListTile(
            leading: const Icon(Icons.tune_rounded),
            title: const Text('Android notification settings'),
            subtitle: const Text('Sound, vibration and lock screen'),
            trailing: const Icon(Icons.open_in_new_rounded),
            onTap: controller.openNotificationSettings,
          ),
        ],
      ),
    );
  }
}

class _DataCard extends StatelessWidget {
  const _DataCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.settings_backup_restore_rounded),
        title: const Text('Backup & restore'),
        subtitle: const Text('Save everything to a file, or bring it back'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Get.toNamed<void>(AppRoutes.backup),
      ),
    );
  }
}

class _AboutCard extends GetView<SettingsController> {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('About StashNote'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Get.toNamed<void>(AppRoutes.about),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            subtitle: const Text('Everything stays on this device'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Get.toNamed<void>(AppRoutes.privacyPolicy),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Open-source licenses'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showAppLicenses(
              context,
              version: controller.versionLabel.value,
            ),
          ),
          Obx(
            () => ListTile(
              leading: const Icon(Icons.tag_rounded),
              title: const Text('App version'),
              subtitle: Text(controller.versionLabel.value ?? 'Checking…'),
            ),
          ),
        ],
      ),
    );
  }
}
