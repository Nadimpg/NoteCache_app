import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../content/privacy_policy.dart';

/// The privacy policy, bundled with the app so it reads offline.
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: const CustomAppBar(title: 'Privacy policy'),
      body: ResponsiveContent(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            padding,
            AppSpacing.sm,
            padding,
            AppSpacing.xxl,
          ),
          children: [
            Text(
              'Last updated $privacyPolicyUpdated',
              style: text.bodyMedium?.copyWith(color: muted),
            ),
            for (final section in privacyPolicySections) ...[
              const SizedBox(height: AppSpacing.xl),
              Semantics(
                header: true,
                child: Text(section.title, style: text.titleMedium),
              ),
              for (final paragraph in section.paragraphs) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(paragraph, style: text.bodyLarge),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
