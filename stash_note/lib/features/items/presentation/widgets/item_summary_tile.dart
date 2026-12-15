import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/category_icons.dart';
import '../../../../core/widgets/inventory_tile.dart';
import '../../domain/entities/item_summary.dart';

/// Standard list row for an [ItemSummary]. Shared by every feature that
/// lists items (dashboard, lists, search).
class ItemSummaryTile extends StatelessWidget {
  const ItemSummaryTile({
    super.key,
    required this.item,
    required this.onTap,
    required this.onFavoriteChanged,
  });

  final ItemSummary item;
  final VoidCallback onTap;
  final ValueChanged<bool> onFavoriteChanged;

  @override
  Widget build(BuildContext context) {
    // Where it is comes first — that's what users look for.
    final details = [
      item.locationPath ?? item.categoryName ?? 'No place yet',
      if (item.quantity != 1) '×${item.quantity}',
    ].join(' · ');

    return InventoryTile(
      title: item.name,
      subtitle: details,
      icon: CategoryIcons.resolve(item.categoryIconKey),
      imagePath: item.photoPath,
      isFavorite: item.isFavorite,
      onTap: onTap,
      onFavoriteChanged: onFavoriteChanged,
    );
  }
}
