// Golden (screenshot) tests for the design system.
//
// Regenerate after intentional visual changes:
//   flutter test --update-goldens --tags golden
// Font rendering differs between operating systems; goldens are generated
// on macOS. Use `--exclude-tags golden` on other platforms.
@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/core/theme/app_spacing.dart';
import 'package:stash_note/core/widgets/custom_app_bar.dart';
import 'package:stash_note/core/widgets/custom_button.dart';
import 'package:stash_note/core/widgets/custom_text_field.dart';
import 'package:stash_note/core/widgets/empty_state_widget.dart';
import 'package:stash_note/core/widgets/error_state_widget.dart';
import 'package:stash_note/core/widgets/loading_widget.dart';

import '../helpers/test_app.dart';

const _phoneWidth = 390.0;

void main() {
  setUpAll(loadAppFonts);

  Future<void> render(
    WidgetTester t, {
    required Widget child,
    required Size size,
    required Brightness brightness,
    required String file,
  }) async {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(child, brightness: brightness));
    await t.pump(const Duration(milliseconds: 600));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  }

  for (final b in Brightness.values) {
    final mode = b.name;

    testWidgets('foundations $mode', (t) async {
      await render(
        t,
        child: const _FoundationsBoard(),
        size: const Size(_phoneWidth, 1180),
        brightness: b,
        file: 'screens/foundations_$mode.png',
      );
    });

    testWidgets('components $mode', (t) async {
      await render(
        t,
        child: const _ComponentsBoard(),
        size: const Size(_phoneWidth, 1500),
        brightness: b,
        file: 'screens/components_$mode.png',
      );
    });

    testWidgets('states $mode', (t) async {
      await render(
        t,
        child: const _StatesBoard(),
        size: const Size(_phoneWidth * 3 + 2 * AppSpacing.lg, 760),
        brightness: b,
        file: 'screens/states_$mode.png',
      );
    });
  }

  testWidgets('responsive tablet empty state', (t) async {
    await render(
      t,
      child: const Scaffold(
        appBar: CustomAppBar(title: 'Places'),
        body: EmptyStateWidget(
          icon: Icons.house_outlined,
          title: 'Map out your home',
          message:
              'Create places like rooms, cupboards and boxes, then add the '
              'things you keep in them.',
          actionLabel: 'Add a place',
          actionIcon: Icons.add_rounded,
          onAction: _noop,
        ),
      ),
      size: const Size(1024, 700),
      brightness: Brightness.light,
      file: 'screens/tablet_empty_light.png',
    );
  });
}

void _noop() {}

// ─── Boards (test-only showcase content) ─────────────────────────────────

class _FoundationsBoard extends StatelessWidget {
  const _FoundationsBoard();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final swatches = <(String, Color, Color)>[
      ('Primary', s.primary, s.onPrimary),
      ('Primary container', s.primaryContainer, s.onPrimaryContainer),
      ('Secondary container', s.secondaryContainer, s.onSecondaryContainer),
      ('Tertiary container', s.tertiaryContainer, s.onTertiaryContainer),
      ('Error', s.error, s.onError),
      ('Error container', s.errorContainer, s.onErrorContainer),
      ('Surface', s.surface, s.onSurface),
      ('Container lowest', s.surfaceContainerLowest, s.onSurface),
      ('Container', s.surfaceContainer, s.onSurface),
      ('Container highest', s.surfaceContainerHighest, s.onSurfaceVariant),
    ];

    final styles = <(String, TextStyle?)>[
      ('Display small', text.displaySmall),
      ('Headline medium', text.headlineMedium),
      ('Headline small', text.headlineSmall),
      ('Title large', text.titleLarge),
      ('Title medium', text.titleMedium),
      ('Body large', text.bodyLarge),
      ('Body medium', text.bodyMedium),
      ('Label large', text.labelLarge),
      ('Body small', text.bodySmall),
      ('Label small', text.labelSmall),
    ];

    return Scaffold(
      appBar: const CustomAppBar(title: 'Foundations'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text('Color', style: text.titleMedium),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (name, bg, fg) in swatches)
                Container(
                  width: (_phoneWidth - 2 * AppSpacing.lg - AppSpacing.sm) / 2,
                  height: 56,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(color: s.outlineVariant),
                  ),
                  child: Text(
                    name,
                    style: text.labelMedium?.copyWith(color: fg),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Typography', style: text.titleMedium),
          const SizedBox(height: AppSpacing.md),
          for (final (name, style) in styles)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(name, style: style),
            ),
          const SizedBox(height: AppSpacing.lg),
          Text('Spacing · radius', style: text.titleMedium),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final v in [4.0, 8.0, 12.0, 16.0, 24.0, 32.0, 48.0]) ...[
                Container(
                  width: v,
                  height: v,
                  decoration: BoxDecoration(
                    color: s.primaryContainer,
                    borderRadius: AppRadius.smAll,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ComponentsBoard extends StatelessWidget {
  const _ComponentsBoard();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title.toUpperCase(),
            style: text.labelSmall?.copyWith(letterSpacing: 1.2),
          ),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );

    Widget item(String name, String path, IconData icon, {bool fav = false}) =>
        Card(
          child: ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: s.secondaryContainer,
                borderRadius: AppRadius.mdAll,
              ),
              child: Icon(icon, color: s.onSecondaryContainer),
            ),
            title: Text(name),
            subtitle: Text(path),
            trailing: Icon(
              fav ? Icons.star_rounded : Icons.star_outline_rounded,
              color: fav ? s.tertiary : s.onSurfaceVariant,
            ),
          ),
        );

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Wardrobe',
        subtitle: 'Home › Bedroom › Wardrobe',
        actions: [
          IconButton(
            onPressed: () {},
            tooltip: 'Search',
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            onPressed: () {},
            tooltip: 'More',
            icon: const Icon(Icons.more_vert_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add item'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Places',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          96,
        ),
        children: [
          section('Cards', [
            item(
              'Passport',
              'Study › Desk › Top drawer',
              Icons.badge_outlined,
              fav: true,
            ),
            const SizedBox(height: AppSpacing.sm),
            item(
              'Winter jacket',
              'Bedroom › Wardrobe',
              Icons.checkroom_outlined,
            ),
          ]),
          section('Chips', [
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                FilterChip(
                  label: const Text('Documents'),
                  selected: true,
                  onSelected: (_) {},
                ),
                FilterChip(
                  label: const Text('Clothing'),
                  selected: false,
                  onSelected: (_) {},
                ),
                FilterChip(
                  label: const Text('Tools'),
                  selected: false,
                  onSelected: (_) {},
                ),
              ],
            ),
          ]),
          section('Buttons', [
            CustomButton(
              label: 'Save item',
              icon: Icons.check_rounded,
              isExpanded: true,
              onPressed: () {},
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    label: 'Tonal',
                    variant: CustomButtonVariant.tonal,
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: CustomButton(
                    label: 'Outlined',
                    variant: CustomButtonVariant.outlined,
                    onPressed: () {},
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    label: 'Saving',
                    isLoading: true,
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(
                  child: CustomButton(label: 'Disabled', onPressed: null),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    label: 'Delete',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.outlined,
                    isDestructive: true,
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: CustomButton(
                    label: 'Text',
                    variant: CustomButtonVariant.text,
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ]),
          section('Text fields', [
            const CustomTextField(
              label: 'Item name',
              prefixIcon: Icons.label_outline_rounded,
            ),
            const SizedBox(height: AppSpacing.md),
            CustomTextField(
              label: 'Quantity',
              controller: TextEditingController(text: '2'),
              helperText: 'How many you keep here',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            CustomTextField(
              label: 'Place name',
              controller: TextEditingController(text: 'Wardrobe'),
              errorText: 'A place with this name already exists here',
            ),
            const SizedBox(height: AppSpacing.md),
            const CustomTextField(
              label: 'Notes',
              hint: 'Anything that helps you find it',
              minLines: 3,
              maxLines: 5,
            ),
          ]),
        ],
      ),
    );
  }
}

class _StatesBoard extends StatelessWidget {
  const _StatesBoard();

  @override
  Widget build(BuildContext context) {
    Widget phone(String title, Widget body) => SizedBox(
      width: _phoneWidth,
      child: Scaffold(
        appBar: CustomAppBar(title: title),
        body: body,
      ),
    );

    return ColoredBox(
      color: Theme.of(context).colorScheme.outlineVariant,
      child: Row(
        children: [
          phone(
            'Places',
            const EmptyStateWidget(
              icon: Icons.inventory_2_outlined,
              title: 'No items here yet',
              message:
                  'Add the things you keep in this place so you can '
                  'find them later.',
              actionLabel: 'Add item',
              actionIcon: Icons.add_rounded,
              onAction: _noop,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          phone(
            'Backup',
            const LoadingWidget(
              message: 'Restoring backup…',
              delay: Duration.zero,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          phone(
            'Search',
            const ErrorStateWidget(
              message:
                  'Your items could not be loaded. Your data is safe — '
                  'please try again.',
              onRetry: _noop,
            ),
          ),
        ],
      ),
    );
  }
}
