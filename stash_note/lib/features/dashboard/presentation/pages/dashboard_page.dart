import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/state/view_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/responsive_content.dart';
import '../../../../core/widgets/search_entry_bar.dart';
import '../../../../core/widgets/ui_message_listener.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../controllers/dashboard_controller.dart';
import '../widgets/category_summary_section.dart';
import '../widgets/dashboard_stats.dart';
import '../widgets/item_preview_section.dart';
import '../widgets/welcome_header.dart';

/// Home tab. [onShowAllItems] / [onShowFavorites] switch shell tabs.
class DashboardPage extends GetView<DashboardController> {
  const DashboardPage({
    super.key,
    required this.onShowAllItems,
    required this.onShowFavorites,
  });

  final VoidCallback onShowAllItems;
  final VoidCallback onShowFavorites;

  /// Wide layouts (two columns) start here, measured on the content area.
  static const double _twoColumnWidth = 760;

  @override
  Widget build(BuildContext context) {
    final padding = AppBreakpoints.pagePaddingOf(context);

    return UiMessageListener(
      messages: controller.messages,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Obx(() {
            final state = controller.state.value;
            final header = Padding(
              padding: EdgeInsets.fromLTRB(
                padding,
                AppSpacing.xl,
                padding,
                AppSpacing.lg,
              ),
              child: WelcomeHeader(
                dateLabel: controller.dateLabel,
                greeting: controller.greeting,
                subtitle: switch (state) {
                  ViewSuccess(:final data) =>
                    'You’re keeping track of ${data.totalItems} '
                        '${data.totalItems == 1 ? 'thing' : 'things'}.',
                  _ => 'Remember where everything is.',
                },
              ),
            );

            return switch (state) {
              ViewLoading() => const LoadingWidget(),
              ViewError(:final failure) => ErrorStateWidget(
                message: failure.message,
                onRetry: controller.load,
              ),
              ViewEmpty() => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ResponsiveContent(child: header),
                  Expanded(
                    child: EmptyStateWidget(
                      icon: Icons.inventory_2_outlined,
                      title: 'Start your stash',
                      message:
                          'Add the things you tend to misplace — documents, '
                          'chargers, spare keys — and find them in seconds.',
                      actionLabel: 'Add your first item',
                      actionIcon: Icons.add_rounded,
                      onAction: controller.addItem,
                    ),
                  ),
                ],
              ),
              ViewSuccess(:final data) => _DashboardContent(
                summary: data,
                header: header,
                padding: padding,
                onShowAllItems: onShowAllItems,
                onShowFavorites: onShowFavorites,
              ),
            };
          }),
        ),
      ),
    );
  }
}

class _DashboardContent extends GetView<DashboardController> {
  const _DashboardContent({
    required this.summary,
    required this.header,
    required this.padding,
    required this.onShowAllItems,
    required this.onShowFavorites,
  });

  final DashboardSummary summary;
  final Widget header;
  final double padding;
  final VoidCallback onShowAllItems;
  final VoidCallback onShowFavorites;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.xl);

    final recent = ItemPreviewSection(
      title: 'Recently added',
      items: summary.recentItems,
      emptyHint: 'Items you add will appear here.',
      onSeeAll: onShowAllItems,
      onOpenItem: controller.openItem,
      onFavoriteChanged: (id, value) =>
          controller.toggleFavorite(id, isFavorite: value),
    );
    final favorites = ItemPreviewSection(
      title: 'Favorites',
      items: summary.favoriteItems,
      emptyHint: 'Tap the star on an item to pin it here.',
      onSeeAll: onShowFavorites,
      onOpenItem: controller.openItem,
      onFavoriteChanged: (id, value) =>
          controller.toggleFavorite(id, isFavorite: value),
    );
    final categories = summary.categories.isEmpty
        ? null
        : CategorySummarySection(
            categories: summary.categories,
            onOpenCategory: controller.openCategory,
          );

    return ResponsiveContent(
      maxWidth: 1080,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= DashboardPage._twoColumnWidth;
          return ListView(
            padding: EdgeInsets.only(
              // Room for the floating action button.
              bottom: AppSpacing.xxxl * 2,
            ),
            children: [
              header,
              Padding(
                padding: EdgeInsets.symmetric(horizontal: padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SearchEntryBar(
                      hint: 'Search your items',
                      onTap: controller.openSearch,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    DashboardStats(summary: summary),
                    gap,
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: recent),
                          const SizedBox(width: AppSpacing.xl),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ?categories,
                                if (categories != null) gap,
                                favorites,
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      ?categories,
                      if (categories != null) gap,
                      recent,
                      gap,
                      favorites,
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
