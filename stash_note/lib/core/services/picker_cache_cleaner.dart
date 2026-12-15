import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'logger_service.dart';

/// Deletes the temporary copies `image_picker` leaves in the app's cache
/// directory. The plugin never removes them, so every photo added (or
/// picked and abandoned) would otherwise stay in cache: on Android a
/// gallery pick is copied to `cache/<uuid>/<name>`, a camera shot is
/// `cache/<uuid><random>.jpg`, and the resized result is
/// `cache/scaled_<name>`. By the time a sweep runs, every photo the app
/// keeps has been copied to `images/items/`.
///
/// Only those patterns are touched, and only when older than [minAge]:
/// a photo being picked right now, or one Android hands back after
/// killing the app mid-capture (`recoverLostPhoto`), is never removed.
class PickerCacheCleaner {
  const PickerCacheCleaner(
    this._logger, {
    this._minAge = const Duration(days: 1),
    this._now = DateTime.now,
  });

  final LoggerService _logger;
  final Duration _minAge;
  final DateTime Function() _now;

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
  );
  static final _image = RegExp(r'\.(jpe?g|png|webp|heic|heif|gif)$');

  /// Sweeps the app's cache directory. Never throws.
  Future<int> sweepAppCache() async {
    try {
      return await sweep(await getTemporaryDirectory());
    } on Object catch (e, s) {
      _logger.error('Picker cache sweep failed', e, s);
      return 0;
    }
  }

  /// Sweeps [cacheDir]; returns how many entries were deleted.
  Future<int> sweep(Directory cacheDir) async {
    if (!cacheDir.existsSync()) return 0;
    final cutoff = _now().subtract(_minAge);
    var deleted = 0;
    for (final entity in cacheDir.listSync(followLinks: false)) {
      final name = p.basename(entity.path);
      final isPickerFile =
          entity is File &&
          _image.hasMatch(name.toLowerCase()) &&
          (name.startsWith('scaled_') || _uuid.hasMatch(name));
      final isPickerDir =
          entity is Directory && _uuid.hasMatch(name) && name.length == 36;
      if (!isPickerFile && !isPickerDir) continue;
      try {
        if (entity.statSync().modified.isAfter(cutoff)) continue;
        await entity.delete(recursive: true);
        deleted++;
      } on FileSystemException catch (e) {
        _logger.warning('Could not delete ${entity.path}', e);
      }
    }
    if (deleted > 0) _logger.info('Removed $deleted temporary photo files');
    return deleted;
  }
}
