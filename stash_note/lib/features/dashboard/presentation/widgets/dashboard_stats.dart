import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/stat_card.dart';
import '../../domain/entities/dashboard_summary.dart';

/// Headline figures: total items (primary), favorites, categories used.
class DashboardStats extends StatelessWidget {
  const DashboardStats({super.key, required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final total = summary.totalItems;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: StatCard(
              value: '$total',
              label: total == 1 ? 'Item saved' : 'Items saved',
              icon: Icons.inventory_2_outlined,
              isPrimary: true,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: StatCard(
              value: '${summary.favoriteCount}',
              label: 'Favorites',
              icon: Icons.star_outline_rounded,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: StatCard(
              value: '${summary.usedCategoryCount}',
              label: 'Categories',
              icon: Icons.category_outlined,
            ),
          ),
        ],
      ),
    );
  }
}
