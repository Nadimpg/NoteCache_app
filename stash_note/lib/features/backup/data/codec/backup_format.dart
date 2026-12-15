/// The StashNote backup file format.
///
/// A ZIP archive containing:
/// * `backup.json` — all records (see `BackupCodec`), tagged with
///   [formatId] and [version];
/// * `images/<name>` — item photos referenced by `items[].photo`.
///
/// Bump [version] for any change older apps can't read, and keep reading
/// every older version.
abstract final class BackupFormat {
  static const formatId = 'stashnote.backup';
  static const version = 1;

  static const dataEntry = 'backup.json';
  static const imagesDir = 'images/';
  static const fileExtension = '.zip';

  /// Photo names inside the archive: `images/` + a plain file name.
  static final photoPath = RegExp(
    r'^images/[A-Za-z0-9][A-Za-z0-9._-]{0,99}\.(jpe?g|png|webp|heic|heif)$',
    caseSensitive: false,
  );

  /// Limits that protect against corrupt or malicious files.
  static const maxDataBytes = 64 * 1024 * 1024;
  static const maxPhotoBytes = 40 * 1024 * 1024;
  static const maxRecords = 200000;
  static const maxIdLength = 64;
}

/// The backup file is not a valid StashNote backup. [message] is shown to
/// the user.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}
