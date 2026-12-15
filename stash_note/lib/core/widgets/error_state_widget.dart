import 'package:material_ui/material_ui.dart';

import 'custom_button.dart';
import 'state_layout.dart';

/// Shown when a screen's content failed to load.
///
/// Named `ErrorStateWidget` (not `ErrorWidget`) because Flutter already
/// defines `ErrorWidget`. Messages must be friendly and actionable — never
/// raw exception text. Pass [onRetry] whenever retrying can help.
class ErrorStateWidget extends StatelessWidget {
  const ErrorStateWidget({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.icon = Icons.error_outline_rounded,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return StateLayout(
      icon: icon,
      title: title,
      message: message,
      badgeColor: scheme.errorContainer,
      iconColor: scheme.onErrorContainer,
      isLiveRegion: true,
      action: onRetry == null
          ? null
          : CustomButton(
              label: retryLabel,
              icon: Icons.refresh_rounded,
              variant: CustomButtonVariant.tonal,
              onPressed: onRetry,
            ),
    );
  }
}
