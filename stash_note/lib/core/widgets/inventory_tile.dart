import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import 'icon_badge.dart';

/// A card row for an item in any list: icon, name, details line, and a
/// favorite toggle.
class InventoryTile extends StatelessWidget {
  const InventoryTile({
    super.key,
    required this.title,
    required this.icon,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteChanged,
    this.subtitle,
    this.imagePath,
  });

  final String title;
  final String? subtitle;
  final IconData icon;

  /// Absolute path of a photo shown instead of [icon], if any.
  final String? imagePath;
  final bool isFavorite;
  final VoidCallback onTap;
  final ValueChanged<bool> onFavoriteChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: imagePath == null
            ? IconBadge(icon: icon)
            : _Thumbnail(path: imagePath!, fallback: icon),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: IconButton(
          onPressed: () => onFavoriteChanged(!isFavorite),
          tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
          isSelected: isFavorite,
          icon: const Icon(Icons.star_outline_rounded),
          selectedIcon: Icon(Icons.star_rounded, color: scheme.tertiary),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.path, required this.fallback});

  static const double size = 44;

  final String path;
  final IconData fallback;

  @override
  Widget build(BuildContext context) {
    final px = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipRRect(
      borderRadius: AppRadius.mdAll,
      child: Image.file(
        File(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        // Decode at display size: keeps long lists light on memory.
        cacheWidth: px,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => IconBadge(icon: fallback, size: size),
      ),
    );
  }
}
