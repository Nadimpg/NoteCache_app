import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/state/view_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../../../../core/widgets/ui_message_listener.dart';
import '../../../items/domain/entities/item_summary.dart';
import '../../../items/presentation/widgets/item_summary_tile.dart';
import '../../domain/usecases/search_items.dart';
import '../controllers/item_search_controller.dart';
import '../widgets/search_filter_bar.dart';

class SearchPage extends GetView<ItemSearchController> {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return UiMessageListener(
      messages: controller.messages,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: TextField(
            controller: controller.textController,
            // Opened from a category card or the favorites tab: show the
            // results first, not the keyboard.
            autofocus: controller.criteria.value.isEmpty,
            onChanged: controller.onTextChanged,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => controller.submitText(),
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: const InputDecoration(
              hintText: 'Search name, description or place',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          actions: [
            Obx(
              () => controller.typedText.value.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      onPressed: controller.clearText,
                      tooltip: 'Clear search text',
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ],
          bottom: const SearchFilterBar(),
        ),
        // Only `state` is read outside the empty branches, so changing a
        // filter rebuilds the list only when new results arrive.
        body: Obx(
          () => switch (controller.state.value) {
            ViewEmpty() when controller.criteria.value.isEmpty =>
              const EmptyStateWidget(
                icon: Icons.search_rounded,
                title: 'Find anything you’ve stashed',
                message:
                    'Search by name, description, room or storage spot — '
                    'or pick a filter above.',
              ),
            ViewEmpty() => const _NoMatches(),
            ViewLoading() => const LoadingWidget(),
            ViewError(:final failure) => ErrorStateWidget(
              message: failure.message,
              onRetry: controller.search,
            ),
            ViewSuccess(:final data) => _Results(items: data),
          },
        ),
      ),
    );
  }
}

class _NoMatches extends GetView<ItemSearchController> {
  const _NoMatches();

  @override
  Widget build(BuildContext context) {
    final criteria = controller.criteria.value;
    final text = criteria.text;
    final message = switch ((text.isEmpty, criteria.hasFilters)) {
      (false, true) => 'Nothing matches “$text” with these filters.',
      (false, false) => 'Nothing matches “$text”. Try a shorter word.',
      _ => 'No items match these filters.',
    };
    return EmptyStateWidget(
      icon: Icons.search_off_rounded,
      title: 'No matches',
      message: message,
      actionLabel: criteria.hasFilters ? 'Clear filters' : null,
      actionIcon: criteria.hasFilters ? Icons.filter_alt_off_outlined : null,
      onAction: criteria.hasFilters ? controller.clearFilters : null,
    );
  }
}

class _Results extends GetView<ItemSearchController> {
  const _Results({required this.items});

  final List<ItemSummary> items;

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);
    final theme = Theme.of(context);
    final count = items.length;
    final countLabel = count >= SearchItems.maxResults
        ? 'Showing the first $count — refine your search to see more'
        : '$count ${count == 1 ? 'item' : 'items'}';

    return ResponsiveContent(
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(
          padding,
          AppSpacing.sm,
          padding,
          AppSpacing.xxl,
        ),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: count + 1,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Semantics(
              liveRegion: true,
              child: Text(
                countLabel,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }
          final item = items[index - 1];
          return ItemSummaryTile(
            key: ValueKey(item.id),
            item: item,
            onTap: () => controller.openItem(item.id),
            onFavoriteChanged: (value) =>
                controller.toggleFavorite(item.id, isFavorite: value),
          );
        },
      ),
    );
  }
}
