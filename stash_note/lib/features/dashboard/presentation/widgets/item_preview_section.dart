import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../items/domain/entities/item_summary.dart';
import '../../../items/presentation/widgets/item_summary_tile.dart';

/// A titled, short list of items with a "See all" link, or a one-line
/// hint when there is nothing to show.
class ItemPreviewSection extends StatelessWidget {
  const ItemPreviewSection({
    super.key,
    required this.title,
    required this.items,
    required this.emptyHint,
    required this.onSeeAll,
    required this.onOpenItem,
    required this.onFavoriteChanged,
  });

  final String title;
  final List<ItemSummary> items;
  final String emptyHint;
  final VoidCallback onSeeAll;
  final ValueChanged<String> onOpenItem;
  final void Function(String id, bool isFavorite) onFavoriteChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title,
          actionLabel: items.isEmpty ? null : 'See all',
          onAction: onSeeAll,
        ),
        if (items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                emptyHint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (final (index, item) in items.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.sm),
            ItemSummaryTile(
              key: ValueKey(item.id),
              item: item,
              onTap: () => onOpenItem(item.id),
              onFavoriteChanged: (value) => onFavoriteChanged(item.id, value),
            ),
          ],
      ],
    );
  }
}
