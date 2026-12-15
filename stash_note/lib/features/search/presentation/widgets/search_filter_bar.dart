import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/category_icons.dart';
import '../../../../core/widgets/option_sheet.dart';
import '../../../items/domain/entities/item_query.dart';
import '../controllers/item_search_controller.dart';

/// Favorites, category, room and sort chips under the search field.
class SearchFilterBar extends GetView<ItemSearchController>
    implements PreferredSizeWidget {
  const SearchFilterBar({super.key});

  static const double _height = 56;
  static const _labelPadding = EdgeInsets.only(
    left: AppSpacing.xxs,
    right: AppSpacing.xs,
  );

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);

    return SizedBox(
      height: _height,
      child: Obx(() {
        final criteria = controller.criteria.value;
        // Read the option lists so labels update once they load.
        controller.categories.length;
        controller.rooms.length;

        final chips = <Widget>[
          FilterChip(
            label: const Text('Favorites'),
            avatar: Icon(
              criteria.favoritesOnly
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
            ),
            labelPadding: _labelPadding,
            showCheckmark: false,
            selected: criteria.favoritesOnly,
            onSelected: controller.setFavoritesOnly,
          ),
          _MenuChip(
            label: controller.categoryLabel,
            icon: Icons.category_outlined,
            isActive: criteria.category is! AnyCategory,
            onTap: () => _chooseCategory(context),
          ),
          _MenuChip(
            label: controller.roomLabel,
            icon: Icons.meeting_room_outlined,
            isActive: criteria.roomId != null,
            onTap: () => _chooseRoom(context),
          ),
          _MenuChip(
            label: switch (criteria.sort) {
              ItemSort.newestFirst => 'Newest',
              ItemSort.nameAscending => 'A–Z',
            },
            icon: Icons.sort_rounded,
            isActive: false,
            tooltip: 'Sort order',
            onTap: () => _chooseSort(context),
          ),
        ];

        return Row(
          children: [
            Expanded(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(
                  padding,
                  AppSpacing.sm,
                  criteria.hasFilters ? AppSpacing.sm : padding,
                  AppSpacing.sm,
                ),
                itemCount: chips.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (_, index) => chips[index],
              ),
            ),
            // Pinned outside the scrolling row so chips never shift when
            // it appears, and it is always reachable.
            if (criteria.hasFilters)
              Padding(
                padding: EdgeInsets.only(right: padding - AppSpacing.sm),
                child: TextButton.icon(
                  onPressed: controller.clearFilters,
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: const Text('Clear'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                ),
              ),
          ],
        );
      }),
    );
  }

  Future<void> _chooseCategory(BuildContext context) async {
    final choice = await showOptionSheet<CategoryFilter>(
      context: context,
      title: 'Category',
      selected: controller.criteria.value.category,
      options: [
        const SheetOption(
          value: AnyCategory(),
          label: 'Any category',
          icon: Icons.all_inclusive_rounded,
        ),
        for (final c in controller.categories)
          SheetOption(
            value: InCategory(c.id),
            label: c.name,
            icon: CategoryIcons.resolve(c.iconKey),
          ),
        const SheetOption(
          value: NoCategory(),
          label: 'No category',
          icon: Icons.label_off_outlined,
        ),
      ],
    );
    if (choice != null) controller.setCategory(choice.value);
  }

  Future<void> _chooseRoom(BuildContext context) async {
    final choice = await showOptionSheet<String?>(
      context: context,
      title: 'Room',
      selected: controller.criteria.value.roomId,
      options: [
        const SheetOption(
          value: null,
          label: 'Any room',
          icon: Icons.all_inclusive_rounded,
        ),
        for (final r in controller.rooms)
          SheetOption(
            value: r.id,
            label: r.name,
            icon: Icons.meeting_room_outlined,
          ),
      ],
    );
    if (choice != null) controller.setRoom(choice.value);
  }

  Future<void> _chooseSort(BuildContext context) async {
    final choice = await showOptionSheet<ItemSort>(
      context: context,
      title: 'Sort by',
      selected: controller.criteria.value.sort,
      options: const [
        SheetOption(
          value: ItemSort.newestFirst,
          label: 'Newest first',
          icon: Icons.schedule_rounded,
        ),
        SheetOption(
          value: ItemSort.nameAscending,
          label: 'Name (A–Z)',
          icon: Icons.sort_by_alpha_rounded,
        ),
      ],
    );
    if (choice != null) controller.setSort(choice.value);
  }
}

/// A chip that opens a choice sheet; filled when its filter is active.
class _MenuChip extends StatelessWidget {
  const _MenuChip({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
    this.tooltip,
  });

  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      avatar: Icon(icon),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: AppSpacing.xxs),
          const Icon(Icons.arrow_drop_down_rounded, size: 18),
        ],
      ),
      tooltip: tooltip,
      labelPadding: SearchFilterBar._labelPadding,
      showCheckmark: false,
      selected: isActive,
      onSelected: (_) => onTap(),
    );
  }
}
