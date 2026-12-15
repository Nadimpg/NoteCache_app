/// A kind of thing the user stores (Documents, Tools, …).
class Category {
  const Category({
    required this.id,
    required this.name,
    this.iconKey,
    this.isDefault = false,
  });

  final String id;
  final String name;

  /// Key resolved to an icon by the presentation layer.
  final String? iconKey;
  final bool isDefault;

  @override
  bool operator ==(Object other) =>
      other is Category &&
      other.id == id &&
      other.name == name &&
      other.iconKey == iconKey &&
      other.isDefault == isDefault;

  @override
  int get hashCode => Object.hash(id, name, iconKey, isDefault);
}
