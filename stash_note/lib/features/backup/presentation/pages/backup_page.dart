import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../../../../core/widgets/ui_message_listener.dart';
import '../../domain/entities/backup_results.dart';
import '../controllers/backup_controller.dart';
import '../widgets/backup_outcome_card.dart';

class BackupPage extends GetView<BackupController> {
  const BackupPage({super.key});

  Future<void> _restore(BuildContext context) async {
    final preview = await controller.chooseBackup();
    if (preview == null) return;
    if (!context.mounted) {
      // The page closed while the file was checked: drop the picked copy.
      await controller.cancelRestore();
      return;
    }
    final policy = await _askPolicy(context, preview);
    if (policy == DuplicatePolicy.replaceExisting && context.mounted) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Replace existing records?',
        message: controller.replaceWarning(preview),
        confirmLabel: 'Replace',
        isDestructive: true,
      );
      if (!confirmed) {
        await controller.cancelRestore();
        return;
      }
    }
    if (policy == null) {
      await controller.cancelRestore();
      return;
    }
    await controller.restore(preview, policy);
  }

  Future<DuplicatePolicy?> _askPolicy(
    BuildContext context,
    BackupPreview preview,
  ) => showDialog<DuplicatePolicy>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Restore this backup?'),
      content: Text(controller.describe(preview)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        if (preview.hasDuplicates) ...[
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(DuplicatePolicy.keepExisting),
            child: const Text('Keep this device’s'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(DuplicatePolicy.replaceExisting),
            child: const Text('Replace'),
          ),
        ] else
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(DuplicatePolicy.keepExisting),
            child: const Text('Restore'),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);
    final theme = Theme.of(context);

    // Built once; only the PopScope below reacts to the task.
    final page = UiMessageListener(
      messages: controller.messages,
      child: Scaffold(
        appBar: const CustomAppBar(title: 'Backup & restore'),
        body: ResponsiveContent(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              padding,
              AppSpacing.sm,
              padding,
              AppSpacing.xxl,
            ),
            children: [
              Obx(
                () => switch (controller.outcome.value) {
                  final outcome? => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: BackupOutcomeCard(outcome: outcome),
                  ),
                  null => const SizedBox.shrink(),
                },
              ),
              _ActionCard(
                icon: Icons.save_alt_rounded,
                title: 'Create a backup',
                message:
                    'Saves your items, places, categories, reminders and '
                    'photos in one file. Keep it somewhere safe, like a '
                    'computer or memory card.',
                button: Obx(
                  () => CustomButton(
                    label: 'Create backup',
                    icon: Icons.archive_outlined,
                    isExpanded: true,
                    isLoading: controller.task.value == BackupTask.exporting,
                    onPressed: controller.isBusy
                        ? null
                        : controller.exportBackup,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _ActionCard(
                icon: Icons.settings_backup_restore_rounded,
                title: 'Restore from a backup',
                message:
                    'Brings back items from a StashNote backup file. '
                    'You’ll see what’s in it, and choose what happens to '
                    'items already on this device, before anything '
                    'changes.',
                button: Obx(
                  () => CustomButton(
                    label: switch (controller.task.value) {
                      BackupTask.checking => 'Checking backup…',
                      BackupTask.restoring => 'Restoring…',
                      _ => 'Choose backup file',
                    },
                    icon: Icons.folder_open_rounded,
                    variant: CustomButtonVariant.outlined,
                    isExpanded: true,
                    isLoading:
                        controller.task.value == BackupTask.checking ||
                        controller.task.value == BackupTask.restoring,
                    onPressed: controller.isBusy
                        ? null
                        : () => _restore(context),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Backup files stay where you save them. StashNote '
                      'never uploads anything.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return Obx(
      () => PopScope(
        // Leaving while a backup is checked or restored would hide the
        // result and skip cleaning up the picked file.
        canPop: switch (controller.task.value) {
          BackupTask.checking || BackupTask.restoring => false,
          _ => true,
        },
        child: page,
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.button,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            button,
          ],
        ),
      ),
    );
  }
}
