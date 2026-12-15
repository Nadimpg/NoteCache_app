import 'dart:async';

import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/categories/domain/entities/category_summary.dart';
import 'package:stash_note/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:stash_note/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:stash_note/features/items/domain/entities/item_query.dart';
import 'package:stash_note/features/items/domain/entities/item_summary.dart';
import 'package:stash_note/features/items/domain/usecases/get_item_summaries.dart';
import 'package:stash_note/features/items/domain/usecases/set_item_favorite.dart';
import 'package:stash_note/features/items/domain/usecases/watch_item_changes.dart';
import 'package:stash_note/features/items/presentation/controllers/item_list_controller.dart';
import 'package:stash_note/features/reminders/domain/usecases/simple_reminder_use_cases.dart';
import 'package:stash_note/features/settings/domain/entities/app_info.dart';
import 'package:stash_note/features/settings/domain/entities/theme_preference.dart';
import 'package:stash_note/features/settings/domain/repositories/settings_repository.dart';
import 'package:stash_note/features/settings/domain/usecases/app_platform_use_cases.dart';
import 'package:stash_note/features/settings/domain/usecases/get_theme_preference.dart';
import 'package:stash_note/features/settings/domain/usecases/set_theme_preference.dart';
import 'package:stash_note/features/settings/presentation/controllers/settings_controller.dart';
import 'package:stash_note/features/settings/presentation/controllers/theme_controller.dart';
import 'package:stash_note/features/shell/presentation/controllers/shell_controller.dart';

import 'mocks.dart';
import 'reminder_fakes.dart';
import 'test_database.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

/// Test-only sample data for widget tests and screenshots.
abstract final class SampleData {
  static ItemSummary item(
    String id,
    String name, {
    String? category,
    String? icon,
    bool fav = false,
    int qty = 1,
  }) => ItemSummary(
    id: id,
    name: name,
    quantity: qty,
    isFavorite: fav,
    createdAt: DateTime(2026, 12, 14),
    categoryName: category,
    categoryIconKey: icon,
  );

  static final items = [
    item('1', 'Passport', category: 'Documents', icon: 'documents', fav: true),
    item(
      '2',
      'Phone charger',
      category: 'Electronics',
      icon: 'electronics',
      qty: 2,
    ),
    item(
      '3',
      'Spare house keys',
      category: 'Personal',
      icon: 'personal',
      fav: true,
    ),
    item('4', 'Cordless drill', category: 'Tools', icon: 'tools'),
    item('5', 'Winter gloves', category: 'Clothing', icon: 'clothing'),
  ];

  static const categories = [
    CategorySummary(
      categoryId: 'd',
      name: 'Documents',
      iconKey: 'documents',
      itemCount: 9,
    ),
    CategorySummary(
      categoryId: 'e',
      name: 'Electronics',
      iconKey: 'electronics',
      itemCount: 7,
    ),
    CategorySummary(
      categoryId: 't',
      name: 'Tools',
      iconKey: 'tools',
      itemCount: 4,
    ),
    CategorySummary(categoryId: null, name: null, iconKey: null, itemCount: 2),
  ];
}

/// Registers the shell's controllers backed by a mocked item repository.
class ShellFixture {
  ShellFixture({
    List<ItemSummary>? items,
    List<CategorySummary> categories = SampleData.categories,
    int? total,
  }) {
    final list = items ?? SampleData.items;
    when(() => itemRepo.changes).thenAnswer((_) => changes.stream);
    when(() => itemRepo.countItems())
        .thenAnswer((_) async => Success(total ?? list.length));
    when(
      () => itemRepo.countItems(favoritesOnly: true),
    ).thenAnswer((_) async => Success(list.where((i) => i.isFavorite).length));
    when(() => itemRepo.getItemSummaries(any())).thenAnswer((inv) async {
      final q = inv.positionalArguments.single as ItemQuery;
      var result = q.favoritesOnly
          ? list.where((i) => i.isFavorite).toList()
          : list;
      if (q.limit != null) result = result.take(q.limit!).toList();
      return Success(result);
    });
    when(
      () => itemRepo.setFavorite(any(), isFavorite: any(named: 'isFavorite')),
    ).thenAnswer((_) async => const Success(null));
    when(() => categoryRepo.getCategorySummaries())
        .thenAnswer((_) async => Success(categories));
    when(() => settingsRepo.getThemePreference())
        .thenAnswer((_) async => const Success(ThemePreference.system));
    when(() => platform.appInfo()).thenAnswer(
      (_) async => const Success(AppInfo(version: '1.0.0', buildNumber: 1)),
    );
    when(() => platform.openNotificationSettings())
        .thenAnswer((_) async => const Success(null));
  }

  final itemRepo = MockItemRepository();
  final categoryRepo = MockCategoryRepository();
  final settingsRepo = MockSettingsRepository();
  final platform = MockAppPlatformGateway();
  final scheduler = FakeNotificationScheduler();
  final changes = StreamController<void>.broadcast();

  void register() {
    Get.testMode = true;
    Get.put(ShellController());
    Get.put(
      DashboardController(
        getSummary: GetDashboardSummary(itemRepo, categoryRepo),
        setFavorite: SetItemFavorite(itemRepo),
        watchChanges: WatchItemChanges(itemRepo),
        clock: FakeClock(DateTime(2026, 12, 14, 9, 30)),
      ),
    );
    for (final mode in ItemListMode.values) {
      Get.put(
        ItemListController(
          mode: mode,
          getItemSummaries: GetItemSummaries(itemRepo),
          setItemFavorite: SetItemFavorite(itemRepo),
          watchItemChanges: WatchItemChanges(itemRepo),
        ),
        tag: mode.tag,
      );
    }
    Get.put(
      ThemeController(
        getThemePreference: GetThemePreference(settingsRepo),
        setThemePreference: SetThemePreference(settingsRepo),
      ),
    );
    Get.put(
      SettingsController(
        getAppInfo: GetAppInfo(platform),
        getPermission: GetNotificationPermission(scheduler),
        requestPermission: RequestNotificationPermission(scheduler),
        openNotificationSettings: OpenNotificationSettings(platform),
      ),
    );
  }

  Future<void> dispose() async {
    await changes.close();
    Get.reset();
  }
}
