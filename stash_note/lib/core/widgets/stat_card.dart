import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// A compact figure with a label, e.g. "128 · Items saved".
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    this.isPrimary = false,
  });

  final String value;
  final String label;
  final IconData icon;

  /// Uses the accent container for the screen's headline figure.
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = isPrimary ? scheme.onPrimaryContainer : scheme.onSurface;
    final muted = isPrimary
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;

    return Semantics(
      container: true,
      label: '$value $label',
      excludeSemantics: true,
      child: Card(
        color: isPrimary ? scheme.primaryContainer : null,
        shape: isPrimary
            ? const RoundedRectangleBorder(borderRadius: AppRadius.lgAll)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 22, color: muted),
              const SizedBox(height: AppSpacing.md),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: theme.textTheme.headlineMedium?.copyWith(color: fg),
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
