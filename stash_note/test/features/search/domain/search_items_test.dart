import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/items/domain/entities/item_query.dart';
import 'package:stash_note/features/search/domain/entities/search_criteria.dart';
import 'package:stash_note/features/search/domain/usecases/search_items.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockItemRepository repo;

  setUpAll(registerMockFallbacks);
  setUp(() {
    repo = MockItemRepository();
    when(() => repo.getItemSummaries(any()))
        .thenAnswer((_) async => const Success([]));
  });

  Future<ItemQuery> queryFor(SearchCriteria criteria) async {
    await SearchItems(repo)(criteria);
    return verify(() => repo.getItemSummaries(captureAny())).captured.single
        as ItemQuery;
  }

  group('SearchCriteria', () {
    test('empty when there is no text and no filter', () {
      expect(const SearchCriteria().isEmpty, isTrue);
      expect(const SearchCriteria(text: '   ').isEmpty, isTrue);
      expect(
        const SearchCriteria(sort: ItemSort.nameAscending).isEmpty,
        isTrue,
        reason: 'sort alone is not a search',
      );
      expect(const SearchCriteria(text: 'x').isEmpty, isFalse);
      expect(const SearchCriteria(favoritesOnly: true).isEmpty, isFalse);
      expect(const SearchCriteria(roomId: 'r').isEmpty, isFalse);
      expect(const SearchCriteria(category: NoCategory()).isEmpty, isFalse);
    });

    test('value equality ignores surrounding whitespace', () {
      expect(
        const SearchCriteria(text: ' keys '),
        const SearchCriteria(text: 'keys'),
      );
      expect(
        const SearchCriteria(category: InCategory('a')),
        isNot(const SearchCriteria(category: InCategory('b'))),
      );
      expect(
        const SearchCriteria().withText('keys').hashCode,
        const SearchCriteria(text: 'keys').hashCode,
      );
    });

    test('with… methods change one thing; room can be cleared', () {
      final c = const SearchCriteria()
          .withText('keys')
          .withCategory(const InCategory('tools'))
          .withRoom('garage')
          .withFavoritesOnly(true)
          .withSort(ItemSort.nameAscending);
      expect(c.text, 'keys');
      expect(c.category, const InCategory('tools'));
      expect(c.roomId, 'garage');
      expect(c.favoritesOnly, isTrue);
      expect(c.sort, ItemSort.nameAscending);
      expect(c.withRoom(null).roomId, isNull);
      expect(c.withRoom(null).category, const InCategory('tools'));
    });

    test('withoutFilters keeps text and sort', () {
      final c = const SearchCriteria(
        text: 'keys',
        category: NoCategory(),
        roomId: 'r',
        favoritesOnly: true,
        sort: ItemSort.nameAscending,
      ).withoutFilters();
      expect(
        c,
        const SearchCriteria(text: 'keys', sort: ItemSort.nameAscending),
      );
      expect(c.hasFilters, isFalse);
    });
  });

  group('SearchItems', () {
    test('empty criteria return nothing without querying', () async {
      final result = await SearchItems(repo)(const SearchCriteria(text: ' '));
      expect(result.valueOrNull, isEmpty);
      verifyNever(() => repo.getItemSummaries(any()));
    });

    test('maps text, filters and sort to the query, capped', () async {
      final query = await queryFor(
        const SearchCriteria(
          text: '  keys ',
          category: InCategory('tools'),
          roomId: 'garage',
          favoritesOnly: true,
          sort: ItemSort.nameAscending,
        ),
      );
      expect(
        query,
        const ItemQuery(
          searchText: 'keys',
          category: InCategory('tools'),
          roomId: 'garage',
          favoritesOnly: true,
          sort: ItemSort.nameAscending,
          limit: SearchItems.maxResults,
        ),
      );
    });

    test('filters without text send no search text', () async {
      final query = await queryFor(const SearchCriteria(favoritesOnly: true));
      expect(query.searchText, isNull);
      expect(query.favoritesOnly, isTrue);
      expect(query.sort, ItemSort.newestFirst);
    });
  });
}
