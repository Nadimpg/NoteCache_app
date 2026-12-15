import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/state/view_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/ui_message_listener.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/usecases/group_reminders.dart';
import '../controllers/reminders_controller.dart';
import '../widgets/reminder_tile.dart';

class RemindersPage extends GetView<RemindersController> {
  const RemindersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return UiMessageListener(
      messages: controller.messages,
      child: Scaffold(
        appBar: const CustomAppBar(title: 'Reminders'),
        floatingActionButton: Obx(
          () => controller.state.value is ViewSuccess
              ? FloatingActionButton.extended(
                  onPressed: controller.createReminder,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New reminder'),
                )
              : const SizedBox.shrink(),
        ),
        body: Obx(
          () => switch (controller.state.value) {
            ViewLoading() => const LoadingWidget(),
            ViewError(:final failure) => ErrorStateWidget(
              message: failure.message,
              onRetry: controller.load,
            ),
            ViewEmpty() => EmptyStateWidget(
              icon: Icons.notifications_none_rounded,
              title: 'No reminders yet',
              message:
                  'Get a heads-up before a warranty ends or something '
                  'expires — open an item to add one, or create your own.',
              actionLabel: 'New reminder',
              actionIcon: Icons.add_rounded,
              onAction: controller.createReminder,
            ),
            ViewSuccess(:final data) => _ReminderList(groups: data),
          },
        ),
      ),
    );
  }
}

class _ReminderList extends GetView<RemindersController> {
  const _ReminderList({required this.groups});

  final ReminderGroups groups;

  List<Widget> _section(String title, List<Reminder> reminders) => [
    if (reminders.isNotEmpty) ...[
      SectionHeader(title: title),
      Card(
        child: Column(
          children: [
            for (final r in reminders)
              Obx(
                () => ReminderTile(
                  reminder: r,
                  now: groups.now,
                  isBusy: controller.busyIds.contains(r.id),
                  onTap: () => controller.openReminder(r),
                  onToggle: (value) => controller.toggle(r, isEnabled: value),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);
    return ResponsiveContent(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          padding,
          AppSpacing.sm,
          padding,
          // Room for the FAB.
          AppSpacing.xxxl + AppSpacing.xxxl,
        ),
        children: [
          Obx(
            () => controller.showPermissionBanner
                ? const _PermissionBanner()
                : const SizedBox.shrink(),
          ),
          ..._section('Upcoming', groups.upcoming),
          ..._section('Needs a date', groups.needsDate),
          ..._section('Past', groups.past),
        ],
      ),
    );
  }
}

class _PermissionBanner extends GetView<RemindersController> {
  const _PermissionBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Card(
        color: scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    color: scheme.onErrorContainer,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Notifications are off, so reminders can’t alert you.',
                      style: TextStyle(color: scheme.onErrorContainer),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: controller.allowNotifications,
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onErrorContainer,
                  ),
                  child: const Text('Allow'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
