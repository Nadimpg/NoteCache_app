import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/shell/presentation/pages/shell_page.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/shell_fixture.dart';
import '../../../helpers/test_app.dart';

void main() {
  late ShellFixture fixture;

  setUpAll(registerMockFallbacks);
  tearDown(() => fixture.dispose());

  Future<void> pumpShell(
    WidgetTester t, {
    Size size = const Size(400, 900),
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    fixture.register();
    await t.pumpWidget(testApp(const ShellPage()));
    await t.pumpAndSettle();
  }

  testWidgets('shows header, search, stats, categories and sections', (
    t,
  ) async {
    fixture = ShellFixture(total: 22);
    await pumpShell(t, size: const Size(400, 2000));

    expect(find.text('Good morning'), findsOneWidget);
    expect(find.text('MONDAY, 14 DECEMBER'), findsOneWidget);
    expect(find.text('Search your items'), findsOneWidget);
    expect(find.bySemanticsLabel('22 Items saved'), findsOneWidget);
    expect(find.bySemanticsLabel('2 Favorites'), findsOneWidget);
    expect(find.bySemanticsLabel('3 Categories'), findsOneWidget);
    expect(find.bySemanticsLabel('Documents, 9 items'), findsOneWidget);
    expect(find.bySemanticsLabel('No category, 2 items'), findsOneWidget);
    expect(find.text('Recently added'), findsOneWidget);
    expect(find.text('Phone charger'), findsOneWidget);
    expect(find.text('Electronics · ×2'), findsOneWidget);
    expect(find.text('Add item'), findsOneWidget, reason: 'quick add on Home');
  });

  testWidgets('favorites section shows a hint when none are starred', (
    t,
  ) async {
    fixture = ShellFixture(items: [SampleData.item('1', 'Drill')]);
    await pumpShell(t, size: const Size(400, 1600));
    expect(
      find.text('Tap the star on an item to pin it here.'),
      findsOneWidget,
    );
  });

  testWidgets('empty stash shows the onboarding empty state', (t) async {
    fixture = ShellFixture(items: [], categories: []);
    await pumpShell(t);
    expect(find.text('Start your stash'), findsOneWidget);
    expect(find.text('Add your first item'), findsOneWidget);
    expect(find.text('Search your items'), findsNothing);
    expect(
      find.byType(FloatingActionButton),
      findsNothing,
      reason: 'the empty state already offers the add action',
    );
  });

  testWidgets('load error shows retry, which reloads', (t) async {
    fixture = ShellFixture();
    when(() => fixture.categoryRepo.getCategorySummaries())
        .thenAnswer((_) async => const Err(DatabaseFailure()));
    await pumpShell(t);
    expect(find.text(const DatabaseFailure().message), findsOneWidget);

    when(() => fixture.categoryRepo.getCategorySummaries())
        .thenAnswer((_) async => const Success(SampleData.categories));
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.text('Recently added'), findsOneWidget);
  });

  testWidgets('starring an item calls the repository', (t) async {
    fixture = ShellFixture(items: [SampleData.item('9', 'Drill')]);
    await pumpShell(t, size: const Size(400, 1600));
    await t.tap(find.byTooltip('Add to favorites').first);
    await t.pump();
    verify(() => fixture.itemRepo.setFavorite('9', isFavorite: true)).called(1);
  });

  testWidgets('bottom navigation switches tabs; quick add only where useful', (
    t,
  ) async {
    fixture = ShellFixture();
    await pumpShell(t);

    await t.tap(find.text('Favorites').last);
    await t.pumpAndSettle();
    expect(find.text('Spare house keys'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await t.tap(find.text('All items'));
    await t.pumpAndSettle();
    expect(find.text('Winter gloves'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('a dashboard reload does not rebuild the shell', (t) async {
    fixture = ShellFixture();
    await pumpShell(t);
    final before = t.widget(find.byType(NavigationBar));

    fixture.changes.add(null); // any item write reloads the dashboard
    await t.pumpAndSettle();

    expect(
      identical(t.widget(find.byType(NavigationBar)), before),
      isTrue,
      reason: 'only the quick-add button depends on the dashboard',
    );
    expect(find.text('Add item'), findsOneWidget);
  });

  testWidgets('"See all" on Favorites opens the Favorites tab', (t) async {
    fixture = ShellFixture();
    await pumpShell(t, size: const Size(400, 2000));
    await t.tap(find.text('See all').last);
    await t.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Favorites'), findsOneWidget);
  });

  testWidgets('tablets use a navigation rail and two columns', (t) async {
    fixture = ShellFixture();
    await pumpShell(t, size: const Size(1280, 900));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    final recent = t.getTopLeft(find.text('Recently added'));
    final favorites = t.getTopLeft(find.text('Favorites').last);
    expect(favorites.dx, greaterThan(recent.dx), reason: 'side by side');
  });

  testWidgets('meets tap target guideline', (t) async {
    final handle = t.ensureSemantics();
    fixture = ShellFixture();
    await pumpShell(t);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
