import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/category_icons.dart';
import '../../../../core/widgets/icon_badge.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../categories/domain/entities/category_summary.dart';

/// Item counts per category. Tapping one shows its items.
class CategorySummarySection extends StatelessWidget {
  const CategorySummarySection({
    super.key,
    required this.categories,
    required this.onOpenCategory,
  });

  final List<CategorySummary> categories;

  /// Called with the category id (`null` for "No category").
  final ValueChanged<String?> onOpenCategory;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Categories'),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final c in categories)
              _CategoryCountChip(
                summary: c,
                onTap: () => onOpenCategory(c.categoryId),
              ),
          ],
        ),
      ],
    );
  }
}

class _CategoryCountChip extends StatelessWidget {
  const _CategoryCountChip({required this.summary, required this.onTap});

  final CategorySummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = summary.name ?? 'No category';
    final count = summary.itemCount;

    return Semantics(
      container: true,
      button: true,
      label: '$name, $count ${count == 1 ? 'item' : 'items'}',
      hint: 'Show these items',
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconBadge(
                  icon: CategoryIcons.resolve(summary.iconKey),
                  size: 36,
                ),
                const SizedBox(width: AppSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name, style: theme.textTheme.labelLarge),
                    Text('$count', style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
