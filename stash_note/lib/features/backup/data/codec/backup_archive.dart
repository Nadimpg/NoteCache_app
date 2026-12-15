import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

import '../../domain/entities/backup_snapshot.dart';
import 'backup_codec.dart';
import 'backup_format.dart';

/// Reads and writes backup ZIP files. Synchronous and pure (no Flutter),
/// so callers run it on a background isolate.
abstract final class BackupArchive {
  /// Writes [snapshot] to a ZIP at [zipPath]. [photos] maps each archive
  /// photo path (`images/<name>`) to the file to include. Photos are
  /// stored uncompressed (they already are compressed images).
  static void write(
    String zipPath,
    BackupSnapshot snapshot,
    Map<String, String> photos,
  ) {
    final encoder = ZipFileEncoder();
    encoder.create(zipPath);
    try {
      encoder.addArchiveFile(
        ArchiveFile.string(
          BackupFormat.dataEntry,
          jsonEncode(BackupCodec.encode(snapshot)),
        ),
      );
      for (final MapEntry(key: name, value: path) in photos.entries) {
        encoder.addFileSync(File(path), name, ZipFileEncoder.store);
      }
    } finally {
      encoder.closeSync();
    }
  }

  /// Reads and validates the backup at [zipPath].
  ///
  /// With [extractTo], also extracts the photos the backup references into
  /// that directory (only valid images within size limits); the result
  /// maps archive photo path → extracted file. Without it, the result
  /// lists the photos that are present (unchecked) as their own paths.
  ///
  /// Throws [BackupFormatException] for anything that isn't a valid
  /// backup.
  static ReadBackup read(String zipPath, {String? extractTo}) {
    final input = InputFileStream(zipPath);
    try {
      final Archive archive;
      try {
        archive = ZipDecoder().decodeStream(input);
      } on Object {
        throw const BackupFormatException(
          'This file isn’t a StashNote backup (it can’t be opened as a '
          'backup file).',
        );
      }
      final data = archive.findFile(BackupFormat.dataEntry);
      if (data == null || !data.isFile) {
        throw const BackupFormatException(
          'This file isn’t a StashNote backup.',
        );
      }
      if (data.size > BackupFormat.maxDataBytes) {
        throw const BackupFormatException('This backup is too large.');
      }
      final Object? json;
      try {
        json = jsonDecode(utf8.decode(data.readBytes() ?? Uint8List(0)));
      } on FormatException {
        throw const BackupFormatException(
          'This backup is damaged: its data can’t be read.',
        );
      }
      final snapshot = BackupCodec.decode(json);

      final wanted = {for (final item in snapshot.items) ?item.photo};
      final photos = <String, String>{};
      for (final file in archive) {
        if (!file.isFile || !wanted.contains(file.name)) continue;
        if (file.size <= 0 || file.size > BackupFormat.maxPhotoBytes) continue;
        if (extractTo == null) {
          photos[file.name] = file.name;
          continue;
        }
        // The name was validated (no folders, no `..`): safe to join.
        final target = p.join(extractTo, p.basename(file.name));
        final output = OutputFileStream(target);
        try {
          file.decompress(output);
        } on Object {
          output.closeSync();
          _deleteQuietly(target);
          continue;
        }
        output.closeSync();
        if (_looksLikeImage(target)) {
          photos[file.name] = target;
        } else {
          _deleteQuietly(target);
        }
      }
      return ReadBackup(snapshot, photos);
    } finally {
      input.closeSync();
    }
  }

  /// Checks the file signature: JPEG, PNG, WebP or HEIF.
  static bool _looksLikeImage(String path) {
    final RandomAccessFile file;
    try {
      file = File(path).openSync();
    } on FileSystemException {
      return false;
    }
    try {
      final h = file.readSync(12);
      if (h.length < 12) return false;
      final isJpeg = h[0] == 0xFF && h[1] == 0xD8 && h[2] == 0xFF;
      final isPng =
          h[0] == 0x89 && h[1] == 0x50 && h[2] == 0x4E && h[3] == 0x47;
      final isWebp =
          ascii.decode(h.sublist(0, 4), allowInvalid: true) == 'RIFF' &&
          ascii.decode(h.sublist(8, 12), allowInvalid: true) == 'WEBP';
      final isHeif =
          ascii.decode(h.sublist(4, 8), allowInvalid: true) == 'ftyp';
      return isJpeg || isPng || isWebp || isHeif;
    } finally {
      file.closeSync();
    }
  }

  static void _deleteQuietly(String path) {
    try {
      File(path).deleteSync();
    } on FileSystemException {
      // Left in the staging folder, which is deleted afterwards.
    }
  }
}

/// A validated backup and its usable photos.
class ReadBackup {
  const ReadBackup(this.snapshot, this.photos);

  final BackupSnapshot snapshot;

  /// Archive photo path → file (see [BackupArchive.read]).
  final Map<String, String> photos;
}
