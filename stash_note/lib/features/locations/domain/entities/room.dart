/// A top-level place (e.g. "Bedroom") and the names of the storage spots
/// inside it (e.g. "Wardrobe"). Used for suggestions in the item form.
class Room {
  const Room({
    required this.id,
    required this.name,
    this.storageSpots = const [],
  });

  final String id;
  final String name;
  final List<String> storageSpots;

  @override
  bool operator ==(Object other) =>
      other is Room &&
      other.id == id &&
      other.name == name &&
      _listEquals(other.storageSpots, storageSpots);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(storageSpots));

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
