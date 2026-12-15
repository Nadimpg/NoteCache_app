import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/state/view_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/autocomplete_text_field.dart';
import '../../../../core/widgets/category_icons.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/date_field.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/ui_message_listener.dart';
import '../../domain/usecases/item_input_rules.dart';
import '../controllers/item_form_controller.dart';
import '../widgets/item_photo_field.dart';

class ItemFormPage extends GetView<ItemFormController> {
  /// [tag] selects this route's own controller (see `RouteTag`); `null`
  /// uses an untagged one (tests).
  const ItemFormPage({super.key, this._tag});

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
      message: 'Your changes to this item will be lost.',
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
            title: controller.isEditing ? 'Edit item' : 'Add item',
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
              ViewSuccess(:final data) => _ItemForm(data: data, tag: tag),
            },
          ),
        ),
      ),
    );
  }
}

class _ItemForm extends GetView<ItemFormController> {
  const _ItemForm({required this.data, required this._tag});

  final String? _tag;

  @override
  String? get tag => _tag;

  final ItemFormData data;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this item?',
      message:
          '“${controller.nameController.text.trim()}” and its photo will be '
          'permanently removed.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed) await controller.delete();
  }

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);
    const gap = SizedBox(height: AppSpacing.lg);
    final today = controller.today;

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
          Obx(
            () => ItemPhotoField(
              photoPath: controller.photoPath,
              onPick: controller.pickPhoto,
              onRemove: controller.removePhoto,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Obx(
            () => CustomTextField(
              label: 'Name *',
              hint: 'e.g. Passport',
              controller: controller.nameController,
              autofocus: !controller.isEditing,
              maxLength: Validators.nameMaxLength,
              textInputAction: TextInputAction.next,
              errorText: controller.errorFor(ItemFields.name),
              onChanged: (_) => controller.onFieldChanged(),
            ),
          ),
          gap,
          Obx(
            () => DropdownButtonFormField<String>(
              initialValue: controller.selectedCategoryId.value,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Category *',
                errorText: controller.errorFor(ItemFields.category),
              ),
              items: [
                for (final c in data.categories)
                  DropdownMenuItem(
                    value: c.id,
                    child: Row(
                      children: [
                        Icon(CategoryIcons.resolve(c.iconKey), size: 20),
                        const SizedBox(width: AppSpacing.md),
                        Flexible(
                          child: Text(c.name, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                  ),
              ],
              onChanged: controller.selectCategory,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Where is it?'),
          Obx(
            () => AutocompleteTextField(
              label: 'Room *',
              hint: 'e.g. Bedroom',
              prefixIcon: Icons.meeting_room_outlined,
              controller: controller.roomController,
              focusNode: controller.roomFocus,
              suggestionsFor: controller.roomSuggestions,
              maxLength: Validators.nameMaxLength,
              errorText: controller.errorFor(ItemFields.room),
              onChanged: (_) => controller.onFieldChanged(),
            ),
          ),
          gap,
          Obx(
            () => AutocompleteTextField(
              label: 'Storage location',
              hint: 'e.g. Wardrobe, top shelf',
              helperText: 'Optional — the exact spot in the room',
              prefixIcon: Icons.inventory_2_outlined,
              controller: controller.storageController,
              focusNode: controller.storageFocus,
              suggestionsFor: controller.storageSuggestions,
              maxLength: Validators.nameMaxLength,
              errorText: controller.errorFor(ItemFields.storage),
              onChanged: (_) => controller.onFieldChanged(),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Details'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Obx(
                  () => CustomTextField(
                    label: 'Quantity',
                    controller: controller.quantityController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    errorText: controller.errorFor(ItemFields.quantity),
                    onChanged: (_) => controller.onFieldChanged(),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: IconButton.outlined(
                  onPressed: () => controller.changeQuantity(-1),
                  tooltip: 'Decrease quantity',
                  icon: const Icon(Icons.remove_rounded),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: IconButton.outlined(
                  onPressed: () => controller.changeQuantity(1),
                  tooltip: 'Increase quantity',
                  icon: const Icon(Icons.add_rounded),
                ),
              ),
            ],
          ),
          gap,
          Obx(
            () => CustomTextField(
              label: 'Description',
              hint: 'Anything that helps you find or identify it',
              controller: controller.notesController,
              minLines: 3,
              maxLines: 6,
              maxLength: Validators.descriptionMaxLength,
              keyboardType: TextInputType.multiline,
              errorText: controller.errorFor(ItemFields.description),
              onChanged: (_) => controller.onFieldChanged(),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Dates'),
          Obx(
            () => DateField(
              label: 'Purchase date',
              icon: Icons.shopping_bag_outlined,
              value: controller.purchaseDate.value,
              firstDate: DateTime(1950),
              lastDate: today,
              errorText: controller.errorFor(ItemFields.purchaseDate),
              onChanged: controller.setPurchaseDate,
            ),
          ),
          gap,
          Obx(
            () => DateField(
              label: 'Warranty expires',
              icon: Icons.verified_user_outlined,
              value: controller.warrantyExpiresOn.value,
              firstDate: controller.purchaseDate.value ?? DateTime(1950),
              lastDate: DateTime(today.year + 30),
              errorText: controller.errorFor(ItemFields.warrantyExpiresOn),
              onChanged: controller.setWarrantyExpiry,
            ),
          ),
          gap,
          Obx(
            () => DateField(
              label: 'Expiry date',
              icon: Icons.hourglass_bottom_rounded,
              helperText: 'For things like medicine, food or documents',
              value: controller.expiresOn.value,
              firstDate: DateTime(1950),
              lastDate: DateTime(today.year + 30),
              onChanged: controller.setExpiry,
            ),
          ),
          if (controller.isEditing) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  controller.addReminder();
                },
                icon: const Icon(Icons.notification_add_outlined),
                label: const Text('Add reminder'),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Obx(
            () => SwitchListTile(
              value: controller.isFavorite.value,
              onChanged: controller.toggleFavorite,
              contentPadding: EdgeInsets.zero,
              title: const Text('Favorite'),
              subtitle: const Text('Show it on your home screen'),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Obx(
            () => CustomButton(
              label: controller.isEditing ? 'Save changes' : 'Save item',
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
                label: 'Delete item',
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
          const SizedBox(height: AppSpacing.sm),
          Text(
            '* Required',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
