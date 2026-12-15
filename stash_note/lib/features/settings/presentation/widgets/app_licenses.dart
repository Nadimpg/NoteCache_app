import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/icon_badge.dart';

/// Opens Flutter's open-source licenses screen (licenses of every bundled
/// package, collected at build time — works offline).
void showAppLicenses(BuildContext context, {String? version}) {
  showLicensePage(
    context: context,
    applicationName: 'StashNote',
    applicationVersion: version,
    applicationIcon: const Padding(
      padding: EdgeInsets.all(AppSpacing.sm),
      child: IconBadge(icon: Icons.inventory_2_outlined, size: 56),
    ),
  );
}
