import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Centers [child] and caps its width so content stays readable on
/// tablets and in landscape.
class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = AppSpacing.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      // Fill the width up to the cap, so short content stays left-aligned.
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}
