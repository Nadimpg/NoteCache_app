import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// A rounded square holding an icon — the app's standard leading visual.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, this.size = 44});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: AppRadius.mdAll,
        ),
        child: Icon(icon, size: size * 0.5, color: scheme.onSecondaryContainer),
      ),
    );
  }
}
