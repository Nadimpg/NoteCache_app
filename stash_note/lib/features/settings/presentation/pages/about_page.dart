import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/icon_badge.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../controllers/about_controller.dart';
import '../widgets/app_licenses.dart';

/// About StashNote: what the app is, its version and its promises.
class AboutPage extends GetView<AboutController> {
  const AboutPage({super.key});

  static const _promises = [
    (Icons.cloud_off_outlined, 'Works offline, always'),
    (Icons.no_accounts_outlined, 'No account or sign-in'),
    (Icons.block_outlined, 'No ads, tracking or in-app purchases'),
    (Icons.phone_android_outlined, 'Your data stays on this device'),
  ];

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: const CustomAppBar(title: 'About StashNote'),
      body: ResponsiveContent(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            padding,
            AppSpacing.lg,
            padding,
            AppSpacing.xxl,
          ),
          children: [
            const Center(
              child: IconBadge(icon: Icons.inventory_2_outlined, size: 80),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'StashNote',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Obx(
              () => Text(
                switch (controller.versionLabel.value) {
                  null => ' ',
                  final label => 'Version $label',
                },
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'StashNote helps you remember where you keep things — '
              'documents, chargers, tools, spare keys. Save each item with '
              'its room, storage spot, photo and category, find it again in '
              'seconds, and get reminded before a warranty or expiry date '
              'passes.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.xl),
            Card(
              child: Column(
                children: [
                  for (final (icon, label) in _promises)
                    ListTile(leading: Icon(icon), title: Text(label)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy policy'),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
