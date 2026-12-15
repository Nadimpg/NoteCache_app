import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Visual weight of a [CustomButton].
enum CustomButtonVariant {
  /// Primary action of a screen. Use at most one per screen.
  filled,

  /// Secondary action with soft emphasis.
  tonal,

  /// Neutral action next to a primary one.
  outlined,

  /// Lowest emphasis (dialogs, inline actions).
  text,
}

/// The app's standard button.
///
/// Adds three behaviours on top of Material buttons: a loading state that
/// blocks repeat taps, a destructive style, and optional full-width layout.
/// Styling comes from [ThemeData].
class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = CustomButtonVariant.filled,
    this.icon,
    this.isLoading = false,
    this.isDestructive = false,
    this.isExpanded = false,
  });

  final String label;

  /// `null` disables the button.
  final VoidCallback? onPressed;
  final CustomButtonVariant variant;
  final IconData? icon;

  /// Shows a spinner and ignores taps while `true`.
  final bool isLoading;

  /// Uses the error color for actions that delete or discard data.
  final bool isDestructive;

  /// Stretches to the available width.
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // While loading the button keeps its enabled look; IgnorePointer below
    // blocks repeat taps.
    final callback = onPressed;
    final isEnabled = onPressed != null && !isLoading;
    final style = isDestructive ? _destructiveStyle(scheme) : null;
    final child = _ButtonContent(
      label: label,
      icon: icon,
      isLoading: isLoading,
      spinnerColor: onPressed == null
          ? scheme.onSurface.withValues(alpha: 0.38)
          : _foregroundColor(scheme),
    );

    final Widget button = switch (variant) {
      CustomButtonVariant.filled => FilledButton(
        onPressed: callback,
        style: style,
        child: child,
      ),
      CustomButtonVariant.tonal => FilledButton.tonal(
        onPressed: callback,
        style: style,
        child: child,
      ),
      CustomButtonVariant.outlined => OutlinedButton(
        onPressed: callback,
        style: style,
        child: child,
      ),
      CustomButtonVariant.text => TextButton(
        onPressed: callback,
        style: style,
        child: child,
      ),
    };

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: isLoading ? '$label, in progress' : null,
      excludeSemantics: isLoading,
      child: IgnorePointer(
        ignoring: isLoading,
        child: isExpanded
            ? SizedBox(width: double.infinity, child: button)
            : button,
      ),
    );
  }

  Color _foregroundColor(ColorScheme scheme) => switch (variant) {
    CustomButtonVariant.filled =>
      isDestructive ? scheme.onError : scheme.onPrimary,
    CustomButtonVariant.tonal =>
      isDestructive ? scheme.onErrorContainer : scheme.onSecondaryContainer,
    CustomButtonVariant.outlined ||
    CustomButtonVariant.text => isDestructive ? scheme.error : scheme.primary,
  };

  ButtonStyle _destructiveStyle(ColorScheme scheme) => switch (variant) {
    CustomButtonVariant.filled => FilledButton.styleFrom(
      backgroundColor: scheme.error,
      foregroundColor: scheme.onError,
    ),
    CustomButtonVariant.tonal => FilledButton.styleFrom(
      backgroundColor: scheme.errorContainer,
      foregroundColor: scheme.onErrorContainer,
    ),
    CustomButtonVariant.outlined => OutlinedButton.styleFrom(
      foregroundColor: scheme.error,
      side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
    ),
    CustomButtonVariant.text => TextButton.styleFrom(
      foregroundColor: scheme.error,
    ),
  };
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.isLoading,
    required this.spinnerColor,
  });

  final String label;
  final IconData? icon;
  final bool isLoading;
  final Color spinnerColor;

  @override
  Widget build(BuildContext context) {
    final content = isLoading
        ? SizedBox.square(
            key: const ValueKey('loading'),
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: spinnerColor,
            ),
          )
        : Row(
            key: const ValueKey('label'),
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.fast),
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      child: content,
    );
  }
}
