/// A backup file written to temporary storage, ready to be saved.
class BackupFile {
  const BackupFile({
    required this.path,
    required this.fileName,
    required this.itemCount,
    required this.photoCount,
    required this.missingPhotoCount,
  });

  final String path;

  /// Suggested name, e.g. `StashNote-backup-2026-12-14-2240.zip`.
  final String fileName;
  final int itemCount;

  /// Photos included in the file.
  final int photoCount;

  /// Items whose photo file could not be found and was left out.
  final int missingPhotoCount;
}

/// Outcome of exporting: the user saved the file or cancelled.
class ExportReport {
  const ExportReport({required this.file, required this.saved});

  final BackupFile file;
  final bool saved;
}

/// What a backup contains and how it overlaps this device's data.
class BackupPreview {
  const BackupPreview({
    required this.path,
    required this.createdAt,
    required this.itemCount,
    required this.photoCount,
    required this.reminderCount,
    required this.duplicateItemCount,
    required this.duplicateReminderCount,
  });

  final String path;
  final DateTime createdAt;
  final int itemCount;
  final int photoCount;
  final int reminderCount;

  /// Items in the backup that already exist here (same id).
  final int duplicateItemCount;

  /// Reminders in the backup that already exist here.
  final int duplicateReminderCount;

  bool get hasDuplicates =>
      duplicateItemCount > 0 || duplicateReminderCount > 0;
}

/// What to do with records that exist both here and in the backup.
enum DuplicatePolicy {
  /// Keep this device's version; import only new records.
  keepExisting,

  /// Overwrite this device's version with the backup's.
  replaceExisting,
}

/// What a restore changed.
class RestoreSummary {
  const RestoreSummary({
    this.itemsAdded = 0,
    this.itemsReplaced = 0,
    this.itemsSkipped = 0,
    this.remindersAdded = 0,
    this.remindersSkipped = 0,
    this.photosRestored = 0,
    this.photosMissing = 0,
  });

  final int itemsAdded;
  final int itemsReplaced;
  final int itemsSkipped;
  final int remindersAdded;
  final int remindersSkipped;
  final int photosRestored;

  /// Photos the backup referenced but did not contain (or that were not
  /// valid images); those items were restored without a photo.
  final int photosMissing;

  @override
  String toString() =>
      'RestoreSummary(added: $itemsAdded, replaced: $itemsReplaced, '
      'skipped: $itemsSkipped, reminders: $remindersAdded/'
      '$remindersSkipped skipped, photos: $photosRestored, '
      'missing: $photosMissing)';
}
