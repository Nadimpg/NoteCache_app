import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/state/view_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../../../../core/widgets/ui_message_listener.dart';
import '../controllers/item_list_controller.dart';
import '../widgets/item_summary_tile.dart';

/// "All items" or "Favorites" tab, depending on [mode].
class ItemListPage extends GetView<ItemListController> {
  const ItemListPage({super.key, required this.mode});

  final ItemListMode mode;

  @override
  String? get tag => mode.tag;

  @override
  Widget build(BuildContext context) {
    final isFavorites = mode == ItemListMode.favorites;

    return UiMessageListener(
      messages: controller.messages,
      child: Scaffold(
        appBar: CustomAppBar(
          title: isFavorites ? 'Favorites' : 'All items',
          actions: [
            IconButton(
              onPressed: controller.openSearch,
              tooltip: isFavorites
                  ? 'Search and filter favorites'
                  : 'Search and filter',
              icon: const Icon(Icons.search_rounded),
            ),
          ],
        ),
        body: Obx(
          () => switch (controller.state.value) {
            ViewLoading() => const LoadingWidget(),
            ViewError(:final failure) => ErrorStateWidget(
              message: failure.message,
              onRetry: controller.load,
            ),
            ViewEmpty() when isFavorites => const EmptyStateWidget(
              icon: Icons.star_outline_rounded,
              title: 'No favorites yet',
              message:
                  'Tap the star on an item to keep it here for quick access.',
            ),
            ViewEmpty() => EmptyStateWidget(
              icon: Icons.inventory_2_outlined,
              title: 'No items yet',
              message: 'Add the things you want to be able to find later.',
              actionLabel: 'Add item',
              actionIcon: Icons.add_rounded,
              onAction: controller.addItem,
            ),
            ViewSuccess(:final data) => ResponsiveContent(
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(
                  AppBreakpoints.pagePaddingOf(context),
                  AppSpacing.sm,
                  AppBreakpoints.pagePaddingOf(context),
                  // Room for the floating action button.
                  AppSpacing.xxxl * 2,
                ),
                itemCount: data.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final item = data[index];
                  return ItemSummaryTile(
                    key: ValueKey(item.id),
                    item: item,
                    onTap: () => controller.openItem(item.id),
                    onFavoriteChanged: (value) =>
                        controller.toggleFavorite(item.id, isFavorite: value),
                  );
                },
              ),
            ),
          },
        ),
      ),
    );
  }
}
