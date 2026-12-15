import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/categories/domain/entities/category_summary.dart';
import 'package:stash_note/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:stash_note/features/items/domain/entities/item_query.dart';
import 'package:stash_note/features/items/domain/entities/item_summary.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockItemRepository items;
  late MockCategoryRepository categories;

  final recent = [
    ItemSummary(
      id: 'r',
      name: 'R',
      quantity: 1,
      isFavorite: false,
      createdAt: DateTime(2026),
    ),
  ];
  final favs = [
    ItemSummary(
      id: 'f',
      name: 'F',
      quantity: 1,
      isFavorite: true,
      createdAt: DateTime(2026),
    ),
  ];
  const cats = [
    CategorySummary(
      categoryId: 'c',
      name: 'Tools',
      iconKey: 'tools',
      itemCount: 3,
    ),
    CategorySummary(categoryId: null, name: null, iconKey: null, itemCount: 1),
  ];

  setUpAll(registerMockFallbacks);
  setUp(() {
    items = MockItemRepository();
    categories = MockCategoryRepository();
    when(() => items.countItems()).thenAnswer((_) async => const Success(4));
    when(() => items.countItems(favoritesOnly: true))
        .thenAnswer((_) async => const Success(1));
    when(() => items.getItemSummaries(any())).thenAnswer((inv) async {
      final q = inv.positionalArguments.single as ItemQuery;
      return Success(q.favoritesOnly ? favs : recent);
    });
    when(() => categories.getCategorySummaries())
        .thenAnswer((_) async => const Success(cats));
  });

  test('combines counts, categories and both lists', () async {
    final summary = (await GetDashboardSummary(
      items,
      categories,
    )()).valueOrNull!;
    expect(summary.totalItems, 4);
    expect(summary.favoriteCount, 1);
    expect(summary.usedCategoryCount, 1, reason: 'uncategorized excluded');
    expect(summary.recentItems, recent);
    expect(summary.favoriteItems, favs);
    expect(summary.isEmpty, isFalse);

    final queries = verify(() => items.getItemSummaries(captureAny())).captured
        .cast<ItemQuery>();
    expect(queries.map((q) => (q.favoritesOnly, q.limit)), [
      (false, GetDashboardSummary.recentLimit),
      (true, GetDashboardSummary.favoritesLimit),
    ]);
  });

  test('fails as a whole if any part fails', () async {
    when(() => categories.getCategorySummaries())
        .thenAnswer((_) async => const Err(DatabaseFailure()));
    final result = await GetDashboardSummary(items, categories)();
    expect(result.failureOrNull, isA<DatabaseFailure>());
  });
}
