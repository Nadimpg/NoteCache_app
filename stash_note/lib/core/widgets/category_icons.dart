import 'package:material_ui/material_ui.dart';

/// Maps stored category icon keys to icons. Keys are stable strings saved
/// in the database; unknown or missing keys fall back to a generic icon.
abstract final class CategoryIcons {
  static const IconData fallback = Icons.category_outlined;

  static const Map<String, IconData> _icons = {
    'documents': Icons.description_outlined,
    'electronics': Icons.devices_other_outlined,
    'tools': Icons.handyman_outlined,
    'clothing': Icons.checkroom_outlined,
    'kitchen': Icons.kitchen_outlined,
    'personal': Icons.person_outline_rounded,
    'other': Icons.inventory_2_outlined,
  };

  static IconData resolve(String? key) => _icons[key] ?? fallback;
}
