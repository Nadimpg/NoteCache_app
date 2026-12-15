import '../../../../core/error/result.dart';
import '../entities/item.dart';
import '../entities/item_input.dart';
import '../entities/item_query.dart';
import '../entities/item_summary.dart';

abstract interface class ItemRepository {
  /// Emits after every successful change to items, so screens can refresh.
  Stream<void> get changes;

  /// Data was changed outside this repository (a backup restore): emit
  /// on [changes] so screens reload.
  void notifyExternalChange();

  Future<Result<Item>> getItem(String id);

  /// Saves a new item (and its photo). [input] must be validated and
  /// normalized. Rooms/storage spots are created when new.
  Future<Result<Item>> createItem(ItemInput input);

  /// Saves changes, applying [ItemInput.photo] (keep / replace / remove).
  Future<Result<Item>> updateItem(String id, ItemInput input);

  /// Deletes the item, its history and its photo files.
  Future<Result<void>> deleteItem(String id);

  Future<Result<void>> setFavorite(String id, {required bool isFavorite});

  Future<Result<List<ItemSummary>>> getItemSummaries(ItemQuery query);

  /// Number of non-archived items (only favorites when [favoritesOnly]).
  Future<Result<int>> countItems({bool favoritesOnly = false});

  /// Deletes photo files no item references. Returns how many.
  Future<Result<int>> cleanUpOrphanPhotos();
}
