import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import '../../../../core/database/tables.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/image_storage_service.dart';
import '../../../../core/services/logger_service.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/backup_results.dart';
import '../../domain/entities/backup_snapshot.dart';
import '../../domain/repositories/backup_repository.dart';
import '../codec/backup_archive.dart';
import '../codec/backup_format.dart';
import '../datasources/backup_local_data_source.dart';

/// Backups as ZIP files (see [BackupFormat]). Archive work runs on a
/// background isolate so the UI stays smooth.
///
/// Restore order mirrors item saves: photos are copied into app storage
/// first, then one database transaction runs; if it fails the copies are
/// deleted, and replaced photos are deleted only after the commit.
class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(
    this._source,
    this._images,
    this._clock,
    this._ids,
    this._logger, {
    required this._tempDirectory,
  });

  final BackupLocalDataSource _source;
  final ImageStorageService _images;
  final Clock _clock;
  final IdGenerator _ids;
  final LoggerService _logger;
  final Future<Directory> Function() _tempDirectory;

  /// Like `guard`, plus: an invalid backup file becomes a
  /// `ValidationFailure` with its message, and storage errors get a
  /// backup-specific message.
  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    final Result<T> result;
    try {
      return Success(await action());
    } on BackupFormatException catch (e) {
      return Err(ValidationFailure('backup', e.message));
    } catch (e, s) {
      result = await guard<T>(() => Future.error(e, s), logger: _logger);
    }
    return switch (result) {
      Err(failure: StorageFailure()) => const Err(
        StorageFailure(
          'There isn’t enough free storage for this backup. Free up some '
          'space and try again.',
        ),
      ),
      _ => result,
    };
  }

  @override
  Future<Result<BackupFile>> createBackup() => _run(() async {
    final snapshot = await _source.readSnapshot();
    final photos = <String, String>{};
    var missing = 0;
    final items = <BackupItem>[];
    for (final item in snapshot.items) {
      final relative = item.photo;
      if (relative == null) {
        items.add(item);
        continue;
      }
      final file = File(_images.absolutePath(relative));
      final name = '${BackupFormat.imagesDir}${p.basename(relative)}';
      if (BackupFormat.photoPath.hasMatch(name) && await file.exists()) {
        photos[name] = file.path;
        items.add(item.withPhoto(name));
      } else {
        missing++;
        items.add(item.withPhoto(null));
      }
    }

    final dir = Directory(p.join((await _tempDirectory()).path, 'backups'));
    await dir.create(recursive: true);
    final fileName = backupFileName(_clock.now());
    final path = p.join(dir.path, fileName);
    final data = snapshot.withItems(items);
    await Isolate.run(() => BackupArchive.write(path, data, photos));
    _logger.info(
      'Backup written: ${items.length} items, ${photos.length} photos, '
      '$missing missing',
    );
    return BackupFile(
      path: path,
      fileName: fileName,
      itemCount: items.length,
      photoCount: photos.length,
      missingPhotoCount: missing,
    );
  });

  /// `StashNote-backup-2026-12-14-2240.zip`.
  static String backupFileName(DateTime at) {
    String two(int v) => v.toString().padLeft(2, '0');
    return 'StashNote-backup-${at.year}-${two(at.month)}-${two(at.day)}-'
        '${two(at.hour)}${two(at.minute)}${BackupFormat.fileExtension}';
  }

  @override
  Future<void> deleteBackupFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on FileSystemException catch (e) {
      _logger.warning('Could not delete temporary backup', e);
    }
  }

  @override
  Future<Result<BackupPreview>> inspectBackup(String path) => _run(() async {
    final read = await Isolate.run(() => BackupArchive.read(path));
    final s = read.snapshot;
    final duplicateItems = await _source.existingIds(
      Tables.items,
      s.items.map((i) => i.id),
    );
    final duplicateReminders = await _source.existingIds(
      Tables.reminders,
      s.reminders.map((r) => r.id),
    );
    return BackupPreview(
      path: path,
      createdAt: s.createdAt.toLocal(),
      itemCount: s.items.length,
      photoCount: read.photos.length,
      reminderCount: s.reminders.length,
      duplicateItemCount: duplicateItems.length,
      duplicateReminderCount: duplicateReminders.length,
    );
  });

  @override
  Future<Result<RestoreSummary>> restoreBackup(
    String path,
    DuplicatePolicy policy,
  ) => _run(() async {
    final staging = Directory(
      p.join((await _tempDirectory()).path, 'restore-${_ids.newId()}'),
    );
    await staging.create(recursive: true);
    final copied = <String>[];
    try {
      final read = await Isolate.run(
        () => BackupArchive.read(path, extractTo: staging.path),
      );
      final snapshot = read.snapshot;
      final existing = await _source.existingIds(
        Tables.items,
        snapshot.items.map((i) => i.id),
      );
      final willImport = policy == DuplicatePolicy.replaceExisting
          ? (String id) => true
          : (String id) => !existing.contains(id);

      var restoredPhotos = 0, missingPhotos = 0;
      final items = <BackupItem>[];
      for (final item in snapshot.items) {
        final photo = item.photo;
        if (photo == null || !willImport(item.id)) {
          items.add(item.withPhoto(null));
          continue;
        }
        final staged = read.photos[photo];
        if (staged == null) {
          missingPhotos++;
          items.add(item.withPhoto(null));
          continue;
        }
        final relative = await _images.saveItemPhoto(staged);
        copied.add(relative);
        restoredPhotos++;
        items.add(item.withPhoto(relative));
      }

      final RestoreOutcome outcome;
      try {
        outcome = await _source.restore(snapshot.withItems(items), policy);
      } catch (_) {
        await _images.deleteAll(copied);
        rethrow;
      }
      await _images.deleteAll(outcome.replacedPhotoPaths);
      final s = outcome.summary;
      final summary = RestoreSummary(
        itemsAdded: s.itemsAdded,
        itemsReplaced: s.itemsReplaced,
        itemsSkipped: s.itemsSkipped,
        remindersAdded: s.remindersAdded,
        remindersSkipped: s.remindersSkipped,
        photosRestored: restoredPhotos,
        photosMissing: missingPhotos,
      );
      _logger.info('Backup restored: $summary');
      return summary;
    } catch (_) {
      // A failure before the transaction (e.g. a full disk while copying
      // photos) must not leave copies behind either.
      await _images.deleteAll(copied);
      rethrow;
    } finally {
      try {
        await staging.delete(recursive: true);
      } on FileSystemException catch (e) {
        _logger.warning('Could not remove restore staging folder', e);
      }
    }
  });
}
