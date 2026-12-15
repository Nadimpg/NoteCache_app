import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/core/theme/app_spacing.dart';
import 'package:stash_note/core/widgets/custom_app_bar.dart';
import 'package:stash_note/core/widgets/custom_button.dart';
import 'package:stash_note/core/widgets/custom_text_field.dart';
import 'package:stash_note/core/widgets/empty_state_widget.dart';
import 'package:stash_note/core/widgets/error_state_widget.dart';
import 'package:stash_note/core/widgets/loading_widget.dart';

import '../../helpers/test_app.dart';

Widget _page(Widget body) => Scaffold(body: body);

void main() {
  group('CustomButton', () {
    testWidgets('calls onPressed when tapped', (t) async {
      var taps = 0;
      await t.pumpWidget(
        testApp(
          _page(
            Center(
              child: CustomButton(label: 'Save', onPressed: () => taps++),
            ),
          ),
        ),
      );
      await t.tap(find.text('Save'));
      expect(taps, 1);
    });

    testWidgets('loading shows spinner, blocks taps, announces progress', (
      t,
    ) async {
      var taps = 0;
      await t.pumpWidget(
        testApp(
          _page(
            Center(
              child: CustomButton(
                label: 'Save',
                isLoading: true,
                onPressed: () => taps++,
              ),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Save'), findsNothing);
      await t.tap(find.byType(CustomButton));
      expect(taps, 0);
      expect(find.bySemanticsLabel('Save, in progress'), findsOneWidget);
    });

    testWidgets('destructive filled button uses the error color', (t) async {
      await t.pumpWidget(
        testApp(
          _page(
            Center(
              child: CustomButton(
                label: 'Delete',
                isDestructive: true,
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      final ctx = t.element(find.text('Delete'));
      final material = t.widget<Material>(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(Material),
        ),
      );
      expect(material.color, Theme.of(ctx).colorScheme.error);
    });

    testWidgets('expanded button fills the width', (t) async {
      await t.pumpWidget(
        testApp(
          _page(
            Padding(
              padding: const EdgeInsets.all(16),
              child: CustomButton(
                label: 'Go',
                isExpanded: true,
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      expect(t.getSize(find.byType(FilledButton)).width, 800 - 32);
    });

    testWidgets('meets tap target and contrast guidelines', (t) async {
      final handle = t.ensureSemantics();
      for (final b in [Brightness.light, Brightness.dark]) {
        await t.pumpWidget(
          testApp(
            brightness: b,
            _page(
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final v in CustomButtonVariant.values)
                      CustomButton(label: v.name, variant: v, onPressed: () {}),
                    CustomButton(
                      label: 'del',
                      isDestructive: true,
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        await expectLater(t, meetsGuideline(textContrastGuideline));
      }
      handle.dispose();
    });
  });

  group('CustomTextField', () {
    testWidgets('shows validator error on validate', (t) async {
      final formKey = GlobalKey<FormState>();
      await t.pumpWidget(
        testApp(
          _page(
            Form(
              key: formKey,
              child: CustomTextField(
                label: 'Name',
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a name' : null,
              ),
            ),
          ),
        ),
      );
      expect(formKey.currentState!.validate(), isFalse);
      await t.pump();
      expect(find.text('Enter a name'), findsOneWidget);
    });

    testWidgets('external errorText is shown', (t) async {
      await t.pumpWidget(
        testApp(
          _page(
            const CustomTextField(
              label: 'Name',
              errorText: 'Already exists here',
            ),
          ),
        ),
      );
      expect(find.text('Already exists here'), findsOneWidget);
    });

    testWidgets('counter appears only when focused near the limit', (t) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await t.pumpWidget(
        testApp(
          _page(
            CustomTextField(
              label: 'Name',
              controller: controller,
              maxLength: 10,
            ),
          ),
        ),
      );
      await t.tap(find.byType(TextField));
      await t.enterText(find.byType(TextField), 'abc');
      await t.pump();
      expect(find.text('3/10'), findsNothing);
      await t.enterText(find.byType(TextField), 'abcdefghi');
      await t.pump();
      expect(find.text('9/10'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'abcdefghijkl');
      expect(controller.text.length, 10, reason: 'limit is enforced');
    });
  });

  group('CustomAppBar', () {
    testWidgets('renders title and subtitle', (t) async {
      await t.pumpWidget(
        testApp(
          const Scaffold(
            appBar: CustomAppBar(title: 'Wardrobe', subtitle: 'Home › Bedroom'),
          ),
        ),
      );
      expect(find.text('Wardrobe'), findsOneWidget);
      expect(find.text('Home › Bedroom'), findsOneWidget);
    });

    testWidgets('preferred size includes bottom', (t) async {
      const bar = CustomAppBar(
        title: 'x',
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(48),
          child: SizedBox(),
        ),
      );
      expect(bar.preferredSize.height, 64 + 48);
    });
  });

  group('EmptyStateWidget', () {
    testWidgets('shows content and triggers action', (t) async {
      var tapped = false;
      await t.pumpWidget(
        testApp(
          _page(
            EmptyStateWidget(
              icon: Icons.inventory_2_outlined,
              title: 'No items yet',
              message: 'Add things you want to find later.',
              actionLabel: 'Add item',
              onAction: () => tapped = true,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('No items yet'), findsOneWidget);
      expect(find.text('Add things you want to find later.'), findsOneWidget);
      await t.tap(find.text('Add item'));
      expect(tapped, isTrue);
    });

    testWidgets('no action button without a label', (t) async {
      await t.pumpWidget(
        testApp(
          _page(
            const EmptyStateWidget(
              icon: Icons.search_off_rounded,
              title: 'No results',
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(CustomButton), findsNothing);
    });
  });

  group('ErrorStateWidget', () {
    testWidgets('retry calls back', (t) async {
      var retries = 0;
      await t.pumpWidget(
        testApp(
          _page(
            ErrorStateWidget(
              message: 'Your places could not be loaded.',
              onRetry: () => retries++,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Something went wrong'), findsOneWidget);
      await t.tap(find.text('Try again'));
      expect(retries, 1);
    });

    testWidgets('no retry button when onRetry is null', (t) async {
      await t.pumpWidget(
        testApp(_page(const ErrorStateWidget(message: 'Not available.'))),
      );
      await t.pumpAndSettle();
      expect(find.text('Try again'), findsNothing);
    });
  });

  group('LoadingWidget', () {
    double opacity(WidgetTester t) =>
        t.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

    testWidgets('stays hidden during the delay, then fades in', (t) async {
      await t.pumpWidget(
        testApp(_page(const LoadingWidget(message: 'Restoring backup…'))),
      );
      expect(opacity(t), 0);
      await t.pump(const Duration(milliseconds: 299));
      expect(opacity(t), 0);
      await t.pump(const Duration(milliseconds: 2));
      expect(opacity(t), 1);
      expect(find.bySemanticsLabel('Restoring backup…'), findsOneWidget);
    });

    testWidgets('zero delay shows immediately', (t) async {
      await t.pumpWidget(
        testApp(_page(const LoadingWidget(delay: Duration.zero))),
      );
      expect(opacity(t), 1);
    });

    testWidgets('timer is cancelled when removed early', (t) async {
      await t.pumpWidget(testApp(_page(const LoadingWidget())));
      await t.pumpWidget(testApp(_page(const SizedBox())));
      await t.pump(const Duration(seconds: 1)); // must not throw
    });
  });

  group('AppBreakpoints', () {
    Future<(WindowSize, double)> measure(WidgetTester t, double width) async {
      late (WindowSize, double) result;
      t.view.physicalSize = Size(width, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        testApp(
          Builder(
            builder: (context) {
              result = (
                AppBreakpoints.windowSizeOf(context),
                AppBreakpoints.pagePaddingOf(context),
              );
              return const SizedBox();
            },
          ),
        ),
      );
      return result;
    }

    testWidgets('maps widths to window sizes', (t) async {
      expect(await measure(t, 390), (WindowSize.compact, AppSpacing.lg));
      expect(await measure(t, 700), (WindowSize.medium, AppSpacing.xl));
      expect(await measure(t, 1000), (WindowSize.expanded, AppSpacing.xxl));
    });
  });

  testWidgets('state widgets skip motion when animations are disabled', (
    t,
  ) async {
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: testApp(
          _page(
            const EmptyStateWidget(icon: Icons.inbox_outlined, title: 'Empty'),
          ),
        ),
      ),
    );
    await t.pump();
    final opacity = t.widget<Opacity>(
      find.descendant(
        of: find.byType(EmptyStateWidget),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, 1);
  });
}
