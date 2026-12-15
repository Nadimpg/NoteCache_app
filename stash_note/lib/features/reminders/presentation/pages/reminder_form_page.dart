import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/state/view_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/date_field.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../../../../core/widgets/ui_message_listener.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/usecases/reminder_rules.dart';
import '../controllers/reminder_form_controller.dart';
import '../widgets/reminder_labels.dart';

class ReminderFormPage extends GetView<ReminderFormController> {
  /// [tag] selects this route's own controller (see `RouteTag`); `null`
  /// uses an untagged one (tests).
  const ReminderFormPage({super.key, this._tag});

  final String? _tag;

  @override
  String? get tag => _tag;

  Future<void> _onBack(BuildContext context) async {
    if (controller.isBusy) return;
    if (!controller.hasUnsavedChanges) {
      controller.discard();
      return;
    }
    final discard = await showConfirmDialog(
      context,
      title: 'Discard changes?',
      message: 'Your changes to this reminder will be lost.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      isDestructive: true,
    );
    if (discard) controller.discard();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack(context);
      },
      child: UiMessageListener(
        messages: controller.messages,
        child: Scaffold(
          appBar: CustomAppBar(
            title: controller.isEditing ? 'Edit reminder' : 'New reminder',
            leading: IconButton(
              onPressed: () => _onBack(context),
              tooltip: 'Close',
              icon: const Icon(Icons.close_rounded),
            ),
          ),
          body: Obx(
            () => switch (controller.loadState.value) {
              ViewLoading() || ViewEmpty() => const LoadingWidget(),
              ViewError(:final failure) => ErrorStateWidget(
                message: failure.message,
                onRetry: controller.load,
              ),
              ViewSuccess(:final data) => _ReminderForm(data: data, tag: tag),
            },
          ),
        ),
      ),
    );
  }
}

class _ReminderForm extends GetView<ReminderFormController> {
  const _ReminderForm({required this.data, required this._tag});

  final String? _tag;

  @override
  String? get tag => _tag;

  final ReminderFormData data;

  Future<void> _pickTime(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final minutes = controller.minuteOfDay.value;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      helpText: 'Reminder time',
    );
    if (picked != null) {
      controller.setTime(hour: picked.hour, minute: picked.minute);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this reminder?',
      message: 'You won’t be notified about it anymore.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed) await controller.delete();
  }

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);
    const gap = SizedBox(height: AppSpacing.lg);
    final theme = Theme.of(context);
    final itemName = controller.itemName;

    return ResponsiveContent(
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          padding,
          AppSpacing.sm,
          padding,
          AppSpacing.xxl,
        ),
        children: [
          if (itemName != null) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text(itemName),
              subtitle: const Text('Item'),
            ),
            gap,
          ],
          if (data.canChooseKind) ...[_KindSelector(data: data, tag: tag), gap],
          Obx(
            () => switch (controller.kind.value) {
              ReminderKind.custom => _CustomFields(tag: tag),
              final kind => _LeadFields(kind: kind, tag: tag),
            },
          ),
          gap,
          Obx(
            () => _TimeField(
              text: ReminderLabels.time(context, controller.minuteOfDay.value),
              errorText: controller.errorFor(ReminderFields.time),
              onTap: () => _pickTime(context),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Obx(
            () => SwitchListTile(
              value: controller.isEnabled.value,
              onChanged: controller.setEnabled,
              contentPadding: EdgeInsets.zero,
              title: const Text('Reminder on'),
              subtitle: const Text(
                'Turn off to keep it without a notification',
              ),
            ),
          ),
          Obx(() {
            final at = controller.previewFireAt;
            final on = controller.isEnabled.value;
            return Text(
              at == null
                  ? ''
                  : !on
                  ? 'Off — no notification will be shown'
                  : controller.isPreviewPast
                  ? 'This time has passed. Choose a later date or time.'
                  : 'You’ll be reminded ${ReminderLabels.when(context, at)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            );
          }),
          const SizedBox(height: AppSpacing.xl),
          Obx(
            () => CustomButton(
              label: controller.isEditing ? 'Save changes' : 'Save reminder',
              icon: Icons.check_rounded,
              isExpanded: true,
              isLoading: controller.isSaving.value,
              onPressed: controller.isDeleting.value
                  ? null
                  : () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      controller.save();
                    },
            ),
          ),
          if (controller.isEditing) ...[
            const SizedBox(height: AppSpacing.sm),
            Obx(
              () => CustomButton(
                label: 'Delete reminder',
                icon: Icons.delete_outline_rounded,
                variant: CustomButtonVariant.text,
                isDestructive: true,
                isExpanded: true,
                isLoading: controller.isDeleting.value,
                onPressed: controller.isSaving.value
                    ? null
                    : () => _confirmDelete(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KindSelector extends GetView<ReminderFormController> {
  const _KindSelector({required this.data, required this._tag});

  final String? _tag;

  @override
  String? get tag => _tag;

  final ReminderFormData data;

  @override
  Widget build(BuildContext context) {
    final unavailable = [
      for (final MapEntry(:key, :value) in data.kinds.entries)
        if (value != null) '${ReminderLabels.kind(key)}: $value',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(
          () => SizedBox(
            width: double.infinity,
            child: SegmentedButton<ReminderKind>(
              segments: [
                for (final MapEntry(:key, :value) in data.kinds.entries)
                  ButtonSegment(
                    value: key,
                    label: Text(ReminderLabels.kind(key)),
                    icon: Icon(ReminderLabels.icon(key)),
                    enabled: value == null,
                  ),
              ],
              selected: {controller.kind.value},
              showSelectedIcon: false,
              onSelectionChanged: (s) => controller.selectKind(s.single),
            ),
          ),
        ),
        if (unavailable.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            unavailable.join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _CustomFields extends GetView<ReminderFormController> {
  const _CustomFields({required this._tag});

  final String? _tag;

  @override
  String? get tag => _tag;

  @override
  Widget build(BuildContext context) {
    final today = controller.today;
    return Column(
      children: [
        Obx(
          () => CustomTextField(
            label: 'Title *',
            hint: 'e.g. Renew passport',
            controller: controller.titleController,
            autofocus: !controller.isEditing && controller.itemName == null,
            maxLength: Validators.nameMaxLength,
            textCapitalization: TextCapitalization.sentences,
            errorText: controller.errorFor(ReminderFields.title),
            onChanged: (_) => controller.onFieldChanged(),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(
          () => DateField(
            label: 'Date *',
            value: controller.customDate.value,
            firstDate: today,
            lastDate: DateTime(today.year + 30),
            errorText: controller.errorFor(ReminderFields.date),
            onChanged: controller.setCustomDate,
          ),
        ),
      ],
    );
  }
}

class _LeadFields extends GetView<ReminderFormController> {
  const _LeadFields({required this.kind, required this._tag});

  final String? _tag;

  @override
  String? get tag => _tag;

  final ReminderKind kind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = controller.itemDate;
    final label = kind == ReminderKind.warranty ? 'Warranty ends' : 'Expires';

    return Obx(() {
      final dateError = controller.errorFor(ReminderFields.date);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            date == null
                ? '$label: not set on the item'
                : '$label ${ReminderLabels.date(date)}',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Remind me', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final days in reminderLeadDayOptions)
                ChoiceChip(
                  label: Text(ReminderLabels.lead(days)),
                  selected: controller.leadDays.value == days,
                  onSelected: (_) => controller.setLeadDays(days),
                ),
            ],
          ),
          if (dateError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              dateError,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ],
      );
    });
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({required this.text, required this.onTap, this.errorText});

  final String text;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Time, $text',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Time',
            errorText: errorText,
            prefixIcon: const Icon(Icons.schedule_rounded),
          ),
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ),
    );
  }
}
