// Screenshots of the Home dashboard (test-only sample data).
// Regenerate: flutter test --update-goldens --tags golden
@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/features/shell/presentation/pages/shell_page.dart';

import '../helpers/mocks.dart';
import '../helpers/shell_fixture.dart';
import '../helpers/test_app.dart';

void main() {
  setUpAll(() async {
    registerMockFallbacks();
    await loadAppFonts();
  });

  for (final (name, size, brightness, items) in [
    ('dashboard_light', const Size(390, 1500), Brightness.light, null),
    ('dashboard_dark', const Size(390, 1500), Brightness.dark, null),
    (
      'dashboard_empty_light',
      const Size(390, 844),
      Brightness.light,
      <Never>[],
    ),
    ('dashboard_tablet_light', const Size(1280, 860), Brightness.light, null),
  ]) {
    testWidgets(name, (t) async {
      final fixture = ShellFixture(
        items: items,
        categories: items == null ? SampleData.categories : const [],
        total: items == null ? 22 : 0,
      )..register();
      addTearDown(fixture.dispose);
      t.view.physicalSize = size * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(testApp(const ShellPage(), brightness: brightness));
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screens/$name.png'),
      );
    });
  }
}
