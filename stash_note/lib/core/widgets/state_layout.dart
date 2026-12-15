import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Shared centered layout for full-area status messages (empty and error
/// states): a soft icon badge, a title, an optional message and action.
///
/// Fades and rises in gently on first build; no motion when the system
/// asks to reduce animations.
class StateLayout extends StatelessWidget {
  const StateLayout({
    super.key,
    required this.icon,
    required this.title,
    required this.badgeColor,
    required this.iconColor,
    this.message,
    this.action,
    this.isLiveRegion = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final Color badgeColor;
  final Color iconColor;

  /// Announce the content to screen readers when it appears.
  final bool isLiveRegion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = AppMotion.of(context, AppMotion.slow);

    final content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpacing.maxMessageWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: AppRadius.xlAll,
              ),
              child: Icon(icon, size: 32, color: iconColor),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.xl),
            action!,
          ],
        ],
      ),
    );

    return Semantics(
      liveRegion: isLiveRegion,
      container: true,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: AppBreakpoints.pagePaddingOf(context),
            vertical: AppSpacing.xxl,
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: duration,
            curve: AppMotion.enter,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, (1 - t) * AppSpacing.lg),
                child: child,
              ),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}
