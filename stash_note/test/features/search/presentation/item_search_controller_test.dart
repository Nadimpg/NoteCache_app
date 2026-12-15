import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/app/routes/app_routes.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/state/view_state.dart';
import 'package:stash_note/features/categories/domain/entities/category.dart';
import 'package:stash_note/features/categories/domain/usecases/get_categories.dart';
import 'package:stash_note/features/items/domain/entities/item_query.dart';
import 'package:stash_note/features/items/domain/entities/item_summary.dart';
import 'package:stash_note/features/items/domain/usecases/set_item_favorite.dart';
import 'package:stash_note/features/items/domain/usecases/watch_item_changes.dart';
import 'package:stash_note/features/locations/domain/entities/room.dart';
import 'package:stash_note/features/locations/domain/usecases/get_rooms.dart';
import 'package:stash_note/features/search/domain/entities/search_criteria.dart';
import 'package:stash_note/features/search/domain/usecases/search_items.dart';
import 'package:stash_note/features/search/presentation/controllers/item_search_controller.dart';

import '../../../helpers/mocks.dart';

ItemSummary summary(String name) => ItemSummary(
  id: name,
  name: name,
  quantity: 1,
  isFavorite: false,
  createdAt: DateTime(2026),
);

void main() {
  late MockItemRepository items;
  late MockCategoryRepository categories;
  late MockLocationRepository locations;
  late StreamController<void> changes;

  /// Queries the controller sent, in order.
  late List<ItemQuery> queries;

  const debounce = ItemSearchController.debounceDuration;

  setUpAll(registerMockFallbacks);

  setUp(() {
    Get.testMode = true;
    items = MockItemRepository();
    categories = MockCategoryRepository();
    locations = MockLocationRepository();
    changes = StreamController<void>.broadcast();
    queries = [];
    when(() => items.changes).thenAnswer((_) => changes.stream);
    when(() => items.getItemSummaries(any())).thenAnswer((inv) async {
      queries.add(inv.positionalArguments.single as ItemQuery);
      return Success([summary('Drill')]);
    });
    when(() => items.setFavorite(any(), isFavorite: any(named: 'isFavorite')))
        .thenAnswer((_) async => const Success(null));
    when(() => categories.getCategories()).thenAnswer(
      (_) async => const Success([
        Category(id: 'tools', name: 'Tools', iconKey: 'tools'),
      ]),
    );
    when(() => locations.getRooms()).thenAnswer(
      (_) async => const Success([Room(id: 'garage', name: 'Garage')]),
    );
  });

  tearDown(() async {
    Get.reset();
    await changes.close();
  });

  Future<ItemSearchController> build(
    WidgetTester tester, [
    SearchCriteria initial = const SearchCriteria(),
  ]) async {
    final controller = Get.put(
      ItemSearchController(
        searchItems: SearchItems(items),
        setFavorite: SetItemFavorite(items),
        watchChanges: WatchItemChanges(items),
        getCategories: GetCategories(categories),
        getRooms: GetRooms(locations),
        initialCriteria: initial,
      ),
    );
    await tester.pump();
    return controller;
  }

  group('route presets', () {
    test('category id, "none" and favorites', () {
      expect(
        ItemSearchController.criteriaFromRoute({
          AppRoutes.categoryParam: 'tools',
        }),
        const SearchCriteria(category: InCategory('tools')),
      );
      expect(
        ItemSearchController.criteriaFromRoute({
          AppRoutes.categoryParam: AppRoutes.noCategoryValue,
          AppRoutes.favoritesParam: '1',
        }),
        const SearchCriteria(category: NoCategory(), favoritesOnly: true),
      );
      expect(
        ItemSearchController.criteriaFromRoute({}),
        const SearchCriteria(),
      );
    });
  });

  testWidgets('nothing set: no query, prompt state', (tester) async {
    final c = await build(tester);
    expect(queries, isEmpty);
    expect(c.state.value, isA<ViewEmpty<List<ItemSummary>>>());
    expect(c.criteria.value.isEmpty, isTrue);
  });

  testWidgets('preset filter searches once on open', (tester) async {
    final c = await build(tester, const SearchCriteria(favoritesOnly: true));
    expect(queries, hasLength(1));
    expect(queries.single.favoritesOnly, isTrue);
    expect(c.state.value, isA<ViewSuccess<List<ItemSummary>>>());
  });

  testWidgets('typing is debounced into a single query', (tester) async {
    final c = await build(tester);
    for (final text in ['k', 'ke', 'key', 'keys']) {
      c.onTextChanged(text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(queries, isEmpty);
    await tester.pump(debounce);
    expect(queries.single.searchText, 'keys');
  });

  testWidgets('whitespace-only edits do not query again', (tester) async {
    final c = await build(tester);
    c.onTextChanged('keys');
    await tester.pump(debounce);
    c.onTextChanged('keys  ');
    await tester.pump(debounce);
    c.submitText(); // textController is empty here: clears the text
    await tester.pump();
    expect(queries, hasLength(1));
  });

  testWidgets('filters apply immediately; repeats are skipped', (tester) async {
    final c = await build(tester);
    c.setCategory(const InCategory('tools'));
    await tester.pump();
    expect(queries, hasLength(1));
    expect(queries.last.category, const InCategory('tools'));

    c.setCategory(const InCategory('tools'));
    c.setRoom(null);
    c.setFavoritesOnly(false);
    await tester.pump();
    expect(queries, hasLength(1), reason: 'nothing changed');

    c.setRoom('garage');
    await tester.pump();
    c.setFavoritesOnly(true);
    await tester.pump();
    c.setSort(ItemSort.nameAscending);
    await tester.pump();
    expect(queries, hasLength(4));
    expect(
      queries.last,
      const ItemQuery(
        category: InCategory('tools'),
        roomId: 'garage',
        favoritesOnly: true,
        sort: ItemSort.nameAscending,
        limit: SearchItems.maxResults,
      ),
    );
  });

  testWidgets('sort alone does not search', (tester) async {
    final c = await build(tester);
    c.setSort(ItemSort.nameAscending);
    await tester.pump();
    expect(queries, isEmpty);
  });

  testWidgets('clear filters keeps text; with no text shows prompt', (
    tester,
  ) async {
    final c = await build(tester, const SearchCriteria(favoritesOnly: true));
    c.textController.text = 'drill';
    c.submitText();
    await tester.pump();
    c.clearFilters();
    await tester.pump();
    expect(queries.last.favoritesOnly, isFalse);
    expect(queries.last.searchText, 'drill');

    c.clearText();
    await tester.pump(debounce); // the pending debounce is a no-op
    expect(c.typedText.value, isEmpty);
    expect(c.state.value, isA<ViewEmpty<List<ItemSummary>>>());
    expect(queries, hasLength(3), reason: 'empty criteria never query');
  });

  testWidgets('empty results and errors', (tester) async {
    when(() => items.getItemSummaries(any()))
        .thenAnswer((_) async => const Success([]));
    final c = await build(tester, const SearchCriteria(roomId: 'garage'));
    expect(c.state.value, isA<ViewEmpty<List<ItemSummary>>>());

    when(() => items.getItemSummaries(any()))
        .thenAnswer((_) async => const Err(DatabaseFailure()));
    c.setFavoritesOnly(true);
    await tester.pump();
    expect(c.state.value, isA<ViewError<List<ItemSummary>>>());
  });

  testWidgets('results stay visible while new ones load', (tester) async {
    final c = await build(tester, const SearchCriteria(favoritesOnly: true));
    final pending = Completer<Result<List<ItemSummary>>>();
    when(() => items.getItemSummaries(any())).thenAnswer((_) => pending.future);
    c.setSort(ItemSort.nameAscending);
    await tester.pump();
    expect(c.state.value, isA<ViewSuccess<List<ItemSummary>>>());
    pending.complete(Success([summary('Axe')]));
    await tester.pump();
    final data = (c.state.value as ViewSuccess<List<ItemSummary>>).data;
    expect(data.single.name, 'Axe');
  });

  testWidgets('a slow older search cannot overwrite a newer one', (
    tester,
  ) async {
    final c = await build(tester);
    final slow = Completer<Result<List<ItemSummary>>>();
    when(() => items.getItemSummaries(any())).thenAnswer((_) => slow.future);
    c.setFavoritesOnly(true);
    await tester.pump();
    when(() => items.getItemSummaries(any()))
        .thenAnswer((_) async => Success([summary('New')]));
    c.setRoom('garage');
    await tester.pump();
    slow.complete(Success([summary('Old')]));
    await tester.pump();
    final data = (c.state.value as ViewSuccess<List<ItemSummary>>).data;
    expect(data.single.name, 'New');
  });

  testWidgets('item changes refresh results and room choices', (tester) async {
    await build(tester, const SearchCriteria(favoritesOnly: true));
    clearInteractions(locations);
    changes.add(null);
    await tester.pump();
    expect(queries, hasLength(2));
    expect(queries[1], queries[0], reason: 'same criteria, refreshed');
    verify(() => locations.getRooms()).called(1);
  });

  testWidgets('item changes do nothing while nothing is searched', (
    tester,
  ) async {
    await build(tester);
    changes.add(null);
    await tester.pump();
    expect(queries, isEmpty);
  });

  testWidgets('chip labels follow the filters', (tester) async {
    final c = await build(tester);
    expect(c.categoryLabel, 'Category');
    expect(c.roomLabel, 'Room');
    c.setCategory(const InCategory('tools'));
    c.setRoom('garage');
    expect(c.categoryLabel, 'Tools');
    expect(c.roomLabel, 'Garage');
    c.setCategory(const NoCategory());
    expect(c.categoryLabel, 'No category');
    await tester.pump();
  });

  testWidgets('favorite toggle is saved through the repository', (
    tester,
  ) async {
    final c = await build(tester, const SearchCriteria(favoritesOnly: true));
    await c.toggleFavorite('Drill', isFavorite: false);
    verify(() => items.setFavorite('Drill', isFavorite: false)).called(1);
  });
}
