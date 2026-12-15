import 'package:material_ui/material_ui.dart';

/// The app's standard top app bar.
///
/// Flat and tint-free; the background shifts to a container tone once
/// content scrolls beneath it. The back button appears automatically when
/// the route can pop.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.leading,
    this.automaticallyImplyLeading = true,
    this.bottom,
  });

  final String title;

  /// Optional secondary line, e.g. a location breadcrumb.
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final PreferredSizeWidget? bottom;

  static const double _toolbarHeight = 64;

  @override
  Size get preferredSize =>
      Size.fromHeight(_toolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      toolbarHeight: _toolbarHeight,
      title: subtitle == null
          ? Text(title, overflow: TextOverflow.ellipsis)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, overflow: TextOverflow.ellipsis),
                Text(
                  subtitle!,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
      actions: [...actions, if (actions.isNotEmpty) const SizedBox(width: 4)],
      bottom: bottom,
      // Shifts to a container tone when content scrolls beneath it.
      backgroundColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.scrolledUnder)
            ? theme.colorScheme.surfaceContainer
            : theme.colorScheme.surface,
      ),
    );
  }
}
