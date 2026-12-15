import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// One choice in [showOptionSheet].
class SheetOption<T> {
  const SheetOption({required this.value, required this.label, this.icon});

  /// May be `null` (e.g. "Any room").
  final T value;
  final String label;
  final IconData? icon;
}

/// Shows a bottom sheet with a single-choice list and returns the chosen
/// option, or `null` when dismissed. Returning the option (not its value)
/// keeps "chose a null value" distinct from "dismissed".
Future<SheetOption<T>?> showOptionSheet<T>({
  required BuildContext context,
  required String title,
  required List<SheetOption<T>> options,
  required T selected,
}) {
  // Keep a text field from regaining focus (and the keyboard) on close.
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<SheetOption<T>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) =>
        _OptionSheet(title: title, options: options, selected: selected),
  );
}

class _OptionSheet<T> extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<SheetOption<T>> options;
  final T selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.7;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                AppSpacing.sm,
              ),
              child: Semantics(
                header: true,
                child: Text(title, style: theme.textTheme.titleMedium),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                children: [
                  for (final option in options)
                    _OptionTile(
                      option: option,
                      isSelected: option.value == selected,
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

class _OptionTile<T> extends StatelessWidget {
  const _OptionTile({required this.option, required this.isSelected});

  final SheetOption<T> option;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      leading: option.icon == null ? null : Icon(option.icon),
      title: Text(option.label),
      selected: isSelected,
      trailing: isSelected
          ? Icon(Icons.check_rounded, color: colors.primary)
          : null,
      onTap: () => Navigator.of(context).pop(option),
    );
  }
}
