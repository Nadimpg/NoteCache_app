import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/database/app_database.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/core/state/view_state.dart';
import 'package:stash_note/features/categories/data/datasources/category_local_data_source.dart';
import 'package:stash_note/features/categories/data/repositories/category_repository_impl.dart';
import 'package:stash_note/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:stash_note/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:stash_note/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:stash_note/features/items/data/datasources/item_local_data_source.dart';
import 'package:stash_note/features/items/data/repositories/item_repository_impl.dart';
import 'package:stash_note/features/items/domain/entities/item_input.dart';
import 'package:stash_note/features/items/domain/repositories/item_repository.dart';
import 'package:stash_note/features/items/domain/usecases/set_item_favorite.dart';
import 'package:stash_note/features/items/domain/usecases/watch_item_changes.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/test_database.dart';
import '../../../helpers/test_images.dart';

/// Polls until [condition] holds (database calls run on another isolate,
/// so a fixed number of event-loop turns is not enough).
Future<void> until(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('Condition not met in time');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  setUpAll(registerMockFallbacks);
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  DashboardController build(
    ItemRepository items,
    GetDashboardSummary summary, {
    FakeClock? clock,
  }) => DashboardController(
    getSummary: summary,
    setFavorite: SetItemFavorite(items),
    watchChanges: WatchItemChanges(items),
    clock: clock ?? FakeClock(),
  );

  group('with a real database', () {
    late AppDatabase database;
    late ItemRepositoryImpl items;
    late DashboardController controller;
    late TestImages images;

    setUp(() async {
      final clock = FakeClock();
      database = await openTestDatabase(clock: clock);
      images = await TestImages.create();
      items = ItemRepositoryImpl(
        ItemLocalDataSource(
          database,
          SequentialIds(),
          clock,
          images.service.absolutePath,
        ),
        images.service,
        const LoggerService(),
      );
      final categories = CategoryRepositoryImpl(
        CategoryLocalDataSource(database),
        const LoggerService(),
      );
      controller = Get.put(
        build(items, GetDashboardSummary(items, categories), clock: clock),
      );
      await until(() => controller.state.value is! ViewLoading);
    });
    tearDown(() async {
      await database.close();
      await images.dispose();
    });

    DashboardSummary summary() =>
        (controller.state.value as ViewSuccess<DashboardSummary>).data;

    test('empty database shows the empty state', () {
      expect(controller.state.value, isA<ViewEmpty<DashboardSummary>>());
    });

    test('refreshes automatically when items change', () async {
      await items.createItem(const ItemInput(name: 'Passport'));
      await items.createItem(const ItemInput(name: 'Keys', isFavorite: true));
      await until(
        () =>
            controller.state.value is ViewSuccess && summary().totalItems == 2,
      );

      expect(summary().totalItems, 2);
      expect(summary().favoriteCount, 1);
      expect(summary().recentItems.map((i) => i.name), ['Keys', 'Passport']);
      expect(summary().favoriteItems.single.name, 'Keys');
    });

    test('toggleFavorite persists and updates the summary', () async {
      final id = (await items.createItem(const ItemInput(name: 'Passport')))
          .valueOrNull!
          .id;
      await until(() => controller.state.value is ViewSuccess);
      await controller.toggleFavorite(id, isFavorite: true);
      await until(() => summary().favoriteCount == 1);
      expect(summary().favoriteItems.single.id, id);
    });
  });

  group('with mocks', () {
    late MockItemRepository items;
    late StreamController<void> changes;

    setUp(() {
      items = MockItemRepository();
      changes = StreamController<void>.broadcast();
      when(() => items.changes).thenAnswer((_) => changes.stream);
    });
    tearDown(() => changes.close());

    test('load failure shows the error state; retry recovers', () async {
      final summary = _MockGetDashboardSummary();
      when(() => summary())
          .thenAnswer((_) async => const Err(DatabaseFailure()));
      final controller = Get.put(build(items, summary));
      await pumpEventQueue();
      expect(controller.state.value, isA<ViewError<DashboardSummary>>());

      when(() => summary()).thenAnswer((_) async => Success(_summary(3)));
      await controller.load();
      expect(controller.state.value, isA<ViewSuccess<DashboardSummary>>());
    });

    test('a failed background refresh keeps content and reports it', () async {
      final summary = _MockGetDashboardSummary();
      when(() => summary()).thenAnswer((_) async => Success(_summary(3)));
      final controller = Get.put(build(items, summary));
      await pumpEventQueue();

      final messages = <String>[];
      controller.messages.listen(messages.add);
      when(() => summary())
          .thenAnswer((_) async => const Err(DatabaseFailure()));
      changes.add(null);
      await pumpEventQueue();

      expect(controller.state.value, isA<ViewSuccess<DashboardSummary>>());
      expect(messages, [const DatabaseFailure().message]);
    });

    test('favorite failure is reported as a message', () async {
      final summary = _MockGetDashboardSummary();
      when(() => summary()).thenAnswer((_) async => Success(_summary(1)));
      when(() => items.setFavorite(any(), isFavorite: any(named: 'isFavorite')))
          .thenAnswer((_) async => const Err(NotFoundFailure()));
      final controller = Get.put(build(items, summary));
      final messages = <String>[];
      controller.messages.listen(messages.add);
      await controller.toggleFavorite('x', isFavorite: true);
      await pumpEventQueue();
      expect(messages, [const NotFoundFailure().message]);
    });

    test('greeting follows the time of day', () {
      final clock = FakeClock();
      final controller = build(items, _MockGetDashboardSummary(), clock: clock);
      for (final (hour, greeting) in [
        (3, 'Good evening'),
        (8, 'Good morning'),
        (13, 'Good afternoon'),
        (20, 'Good evening'),
      ]) {
        clock.current = DateTime(2026, 12, 14, hour);
        expect(controller.greeting, greeting);
      }
      expect(controller.dateLabel, 'Monday, 14 December');
    });
  });
}

class _MockGetDashboardSummary extends Mock implements GetDashboardSummary {}

DashboardSummary _summary(int total) => DashboardSummary(
  totalItems: total,
  favoriteCount: 0,
  categories: const [],
  recentItems: const [],
  favoriteItems: const [],
);
