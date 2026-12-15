import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../core/services/photo_picker.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/custom_button.dart';

/// Optional item photo: shows the current photo with Change / Remove, or
/// an "Add photo" area. Picking offers camera or gallery.
class ItemPhotoField extends StatelessWidget {
  const ItemPhotoField({
    super.key,
    required this.photoPath,
    required this.onPick,
    required this.onRemove,
  });

  /// Absolute path of the photo to show, or `null`.
  final String? photoPath;
  final ValueChanged<PhotoSource> onPick;
  final VoidCallback onRemove;

  static const double _height = 200;

  Future<void> _chooseSource(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take photo'),
              onTap: () => Navigator.of(context).pop(PhotoSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(context).pop(PhotoSource.gallery),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
    if (source != null) onPick(source);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final path = photoPath;

    if (path == null) {
      return Semantics(
        button: true,
        label: 'Add photo',
        excludeSemantics: true,
        child: Material(
          color: scheme.brightness == Brightness.dark
              ? scheme.surfaceContainerLow
              : scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: scheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _chooseSource(context),
            child: SizedBox(
              height: 132,
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    size: 32,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text('Add photo', style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.xxs),
                  Text('Optional', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: AppRadius.lgAll,
          child: Image.file(
            File(path),
            key: ValueKey(path),
            height: _height,
            fit: BoxFit.cover,
            cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                .round(),
            semanticLabel: 'Item photo',
            errorBuilder: (_, _, _) => Container(
              height: _height,
              color: scheme.surfaceContainer,
              alignment: Alignment.center,
              child: Text(
                'Photo unavailable',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: CustomButton(
                label: 'Change photo',
                icon: Icons.photo_camera_outlined,
                variant: CustomButtonVariant.tonal,
                onPressed: () => _chooseSource(context),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: CustomButton(
                label: 'Remove',
                icon: Icons.delete_outline_rounded,
                variant: CustomButtonVariant.outlined,
                isDestructive: true,
                onPressed: onRemove,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
