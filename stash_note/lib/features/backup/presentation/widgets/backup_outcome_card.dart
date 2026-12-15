import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../controllers/backup_controller.dart';

/// Success or failure of the last backup/restore, with details.
class BackupOutcomeCard extends StatelessWidget {
  const BackupOutcomeCard({super.key, required this.outcome});

  final BackupOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final (background, foreground, icon) = outcome.isSuccess
        ? (
            scheme.primaryContainer,
            scheme.onPrimaryContainer,
            Icons.check_circle_outline_rounded,
          )
        : (
            scheme.errorContainer,
            scheme.onErrorContainer,
            Icons.error_outline_rounded,
          );
    return Semantics(
      liveRegion: true,
      container: true,
      child: Card(
        color: background,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: foreground),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      outcome.title,
                      style: text.titleSmall?.copyWith(color: foreground),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      outcome.details,
                      style: text.bodyMedium?.copyWith(color: foreground),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
