import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';

class WelcomeHeader extends StatelessWidget {
  const WelcomeHeader({
    super.key,
    required this.dateLabel,
    required this.greeting,
    required this.subtitle,
  });

  final String dateLabel;
  final String greeting;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          dateLabel.toUpperCase(),
          style: text.labelSmall?.copyWith(letterSpacing: 1.1),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          header: true,
          child: Text(greeting, style: text.headlineMedium),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(subtitle, style: text.bodyMedium?.copyWith(color: muted)),
      ],
    );
  }
}
