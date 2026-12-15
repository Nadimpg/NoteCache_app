import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../error/exceptions.dart';
import '../utils/id_generator.dart';
import 'logger_service.dart';

/// Stores item photos in the app's private documents directory.
///
/// The database keeps **relative** paths (`images/items/<uuid>.jpg`);
/// [absolutePath] turns them into files. Photos never appear in the
/// user's gallery and survive app restarts.
class ImageStorageService {
  ImageStorageService(this._baseDir, this._ids, this._logger);

  static const String itemPhotoDir = 'images/items';

  final Directory _baseDir;
  final IdGenerator _ids;
  final LoggerService _logger;

  static Future<ImageStorageService> create({
    IdGenerator ids = const IdGenerator(),
    LoggerService logger = const LoggerService(),
  }) async => ImageStorageService(
    await getApplicationDocumentsDirectory(),
    ids,
    logger,
  );

  String absolutePath(String relativePath) =>
      p.join(_baseDir.path, relativePath);

  /// Copies the picked image at [sourcePath] into app storage and returns
  /// its relative path. Throws [FileStorageException].
  Future<String> saveItemPhoto(String sourcePath) async {
    final extension = p.extension(sourcePath).toLowerCase();
    final relative = p.join(
      itemPhotoDir,
      '${_ids.newId()}${extension.isEmpty ? '.jpg' : extension}',
    );
    try {
      final target = File(absolutePath(relative));
      await target.parent.create(recursive: true);
      await File(sourcePath).copy(target.path);
      return relative;
    } on FileSystemException catch (e) {
      throw FileStorageException('Could not save photo', e);
    }
  }

  /// Deletes a stored photo. Missing files are ignored; other errors are
  /// logged (a leftover file is cleaned up by [deleteOrphans] later).
  Future<void> delete(String relativePath) async {
    try {
      final file = File(absolutePath(relativePath));
      if (await file.exists()) await file.delete();
    } on FileSystemException catch (e, s) {
      _logger.warning('Could not delete photo $relativePath', e);
      _logger.error('Photo delete failed', e, s);
    }
  }

  Future<void> deleteAll(Iterable<String> relativePaths) async {
    for (final path in relativePaths) {
      await delete(path);
    }
  }

  /// Removes photo files that no item references. Files modified within
  /// [minAge] are kept, so a save in progress is never affected.
  /// Returns how many files were deleted.
  Future<int> deleteOrphans(
    Set<String> referencedRelativePaths, {
    Duration minAge = const Duration(minutes: 10),
    DateTime? now,
  }) async {
    final dir = Directory(absolutePath(itemPhotoDir));
    if (!await dir.exists()) return 0;
    final referenced = referencedRelativePaths.map(p.normalize).toSet();
    final cutoff = (now ?? DateTime.now()).subtract(minAge);
    var deleted = 0;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final relative = p.normalize(
        p.relative(entity.path, from: _baseDir.path),
      );
      if (referenced.contains(relative)) continue;
      try {
        if ((await entity.lastModified()).isAfter(cutoff)) continue;
        await entity.delete();
        deleted++;
      } on FileSystemException catch (e) {
        _logger.warning('Could not remove orphan photo $relative', e);
      }
    }
    return deleted;
  }
}
