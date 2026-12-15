import 'package:material_ui/material_ui.dart';

import 'custom_button.dart';
import 'state_layout.dart';

/// Shown when a list or screen has no content yet.
///
/// Always explain what will appear here and, when the user can fix it,
/// offer one clear action (e.g. "Add your first place").
class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'actionLabel and onAction must be provided together',
       );

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return StateLayout(
      icon: icon,
      title: title,
      message: message,
      badgeColor: scheme.primaryContainer,
      iconColor: scheme.onPrimaryContainer,
      action: actionLabel == null
          ? null
          : CustomButton(
              label: actionLabel!,
              icon: actionIcon,
              onPressed: onAction,
            ),
    );
  }
}
