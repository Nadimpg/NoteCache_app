import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/state/view_state.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../dashboard/presentation/pages/dashboard_page.dart';
import '../../../items/presentation/controllers/item_list_controller.dart';
import '../../../items/presentation/pages/item_list_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../controllers/shell_controller.dart';

/// Main app frame: bottom navigation on phones, a navigation rail on
/// tablets and in landscape. Tab pages stay alive in an [IndexedStack].
class ShellPage extends GetView<ShellController> {
  const ShellPage({super.key});

  static const _destinations = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.inventory_2_outlined, Icons.inventory_2_rounded, 'All items'),
    (Icons.star_outline_rounded, Icons.star_rounded, 'Favorites'),
    (Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final useRail = AppBreakpoints.windowSizeOf(context) != WindowSize.compact;

    return Obx(() {
      final tab = controller.tab.value;
      final showQuickAdd = tab == ShellTab.allItems || tab == ShellTab.home;
      final body = IndexedStack(
        index: tab.index,
        children: [
          DashboardPage(
            onShowAllItems: () => controller.select(ShellTab.allItems),
            onShowFavorites: () => controller.select(ShellTab.favorites),
          ),
          const ItemListPage(mode: ItemListMode.all),
          const ItemListPage(mode: ItemListMode.favorites),
          const SettingsPage(),
        ],
      );

      return PopScope(
        // Back from another tab returns to Home before leaving the app.
        canPop: tab == ShellTab.home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.select(ShellTab.home);
        },
        child: Scaffold(
          body: useRail
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: tab.index,
                      onDestinationSelected: controller.selectIndex,
                      labelType: NavigationRailLabelType.all,
                      groupAlignment: -0.85,
                      leading: _quickAdd(showQuickAdd, extended: false),
                      destinations: [
                        for (final (icon, selected, label) in _destinations)
                          NavigationRailDestination(
                            icon: Icon(icon),
                            selectedIcon: Icon(selected),
                            label: Text(label),
                          ),
                      ],
                    ),
                    const VerticalDivider(),
                    Expanded(child: body),
                  ],
                )
              : body,
          floatingActionButton: useRail
              ? null
              : _quickAdd(showQuickAdd, extended: true),
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: tab.index,
                  onDestinationSelected: controller.selectIndex,
                  destinations: [
                    for (final (icon, selected, label) in _destinations)
                      NavigationDestination(
                        icon: Icon(icon),
                        selectedIcon: Icon(selected),
                        label: label,
                      ),
                  ],
                ),
        ),
      );
    });
  }

  /// Quick Add button, shown on Home and All items.
  Widget? _quickAdd(bool visible, {required bool extended}) {
    if (!visible) {
      return extended ? null : const SizedBox(height: _railQuickAddHeight);
    }
    return _QuickAdd(
      extended: extended,
      // The empty dashboard has its own "Add your first item" button.
      hideWhenStashEmpty: controller.tab.value == ShellTab.home,
    );
  }

  static const _railQuickAddHeight = AppSpacing.xxxl + 8;
}

/// Only this widget watches the dashboard, so a dashboard reload (after
/// any item write) doesn't rebuild the whole shell.
class _QuickAdd extends StatelessWidget {
  const _QuickAdd({required this.extended, required this.hideWhenStashEmpty});

  final bool extended;
  final bool hideWhenStashEmpty;

  @override
  Widget build(BuildContext context) {
    final dashboard = Get.find<DashboardController>();
    return Obx(() {
      // Read before the flag check: an Obx must always read an Rx.
      final isStashEmpty = dashboard.state.value is ViewEmpty;
      if (hideWhenStashEmpty && isStashEmpty) {
        return extended
            ? const SizedBox.shrink()
            : const SizedBox(height: ShellPage._railQuickAddHeight);
      }
      void open() => Get.toNamed(AppRoutes.itemForm);
      if (!extended) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: FloatingActionButton(
            heroTag: 'quick-add',
            onPressed: open,
            tooltip: 'Add item',
            elevation: 0,
            child: const Icon(Icons.add_rounded),
          ),
        );
      }
      return FloatingActionButton.extended(
        heroTag: 'quick-add',
        onPressed: open,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add item'),
      );
    });
  }
}
