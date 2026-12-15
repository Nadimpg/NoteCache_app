import 'dart:async';

import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/image_storage_service.dart';
import '../../../../core/services/logger_service.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/item_input.dart';
import '../../domain/entities/item_query.dart';
import '../../domain/entities/item_summary.dart';
import '../../domain/entities/photo_change.dart';
import '../../domain/repositories/item_repository.dart';
import '../datasources/item_local_data_source.dart';

/// App-wide singleton (registered in `InitialBinding`) so every screen
/// listens to the same [changes] stream.
///
/// Photo ordering: the new file is written **before** the database
/// change; if the database change fails, the new file is deleted. Old
/// files are deleted only **after** the database change succeeds.
class ItemRepositoryImpl implements ItemRepository {
  ItemRepositoryImpl(this._source, this._images, this._logger);

  final ItemLocalDataSource _source;
  final ImageStorageService _images;
  final LoggerService _logger;
  final _changes = StreamController<void>.broadcast();

  static const _conflict =
      'The selected category no longer exists. Please choose another.';

  @override
  Stream<void> get changes => _changes.stream;

  @override
  void notifyExternalChange() => _changes.add(null);

  Future<Result<T>> _write<T>(Future<T> Function() action) async {
    final result = await guard(
      action,
      logger: _logger,
      conflictMessage: _conflict,
    );
    if (result.isSuccess) _changes.add(null);
    return result;
  }

  /// Copies a newly picked photo into storage, runs [save], and removes
  /// the copy again if [save] throws.
  Future<T> _withNewPhoto<T>(
    PhotoChange photo,
    Future<T> Function(String? newPhoto) save,
  ) async {
    final newPhoto = switch (photo) {
      ReplacePhoto(:final sourcePath) => await _images.saveItemPhoto(
        sourcePath,
      ),
      _ => null,
    };
    try {
      return await save(newPhoto);
    } catch (_) {
      if (newPhoto != null) await _images.delete(newPhoto);
      rethrow;
    }
  }

  @override
  Future<Result<Item>> getItem(String id) =>
      guard(() => _source.getItem(id), logger: _logger);

  @override
  Future<Result<Item>> createItem(ItemInput input) => _write(
    () => _withNewPhoto(
      input.photo,
      (photo) => _source.createItem(input, photoRelativePath: photo),
    ),
  );

  @override
  Future<Result<Item>> updateItem(String id, ItemInput input) =>
      _write(() async {
        final result = await _withNewPhoto(
          input.photo,
          (photo) => _source.updateItem(id, input, photoRelativePath: photo),
        );
        await _images.deleteAll(result.replacedPhotos);
        return result.item;
      });

  @override
  Future<Result<void>> deleteItem(String id) => _write(() async {
    final photos = await _source.deleteItem(id);
    await _images.deleteAll(photos);
  });

  @override
  Future<Result<void>> setFavorite(String id, {required bool isFavorite}) =>
      _write(() => _source.setFavorite(id, isFavorite: isFavorite));

  @override
  Future<Result<List<ItemSummary>>> getItemSummaries(ItemQuery query) =>
      guard(() => _source.getItemSummaries(query), logger: _logger);

  @override
  Future<Result<int>> countItems({bool favoritesOnly = false}) => guard(
    () => _source.countItems(favoritesOnly: favoritesOnly),
    logger: _logger,
  );

  @override
  Future<Result<int>> cleanUpOrphanPhotos() => guard(() async {
    final referenced = await _source.referencedPhotoPaths();
    return _images.deleteOrphans(referenced);
  }, logger: _logger);
}
