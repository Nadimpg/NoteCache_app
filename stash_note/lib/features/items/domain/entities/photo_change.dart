/// What to do with an item's photo when saving.
sealed class PhotoChange {
  const PhotoChange();
}

/// Leave the current photo (or lack of one) as is.
final class KeepPhoto extends PhotoChange {
  const KeepPhoto();

  @override
  bool operator ==(Object other) => other is KeepPhoto;

  @override
  int get hashCode => (KeepPhoto).hashCode;
}

/// Remove the current photo.
final class RemovePhoto extends PhotoChange {
  const RemovePhoto();

  @override
  bool operator ==(Object other) => other is RemovePhoto;

  @override
  int get hashCode => (RemovePhoto).hashCode;
}

/// Use the picked image at [sourcePath] (copied into app storage on save).
final class ReplacePhoto extends PhotoChange {
  const ReplacePhoto(this.sourcePath);

  final String sourcePath;

  @override
  bool operator ==(Object other) =>
      other is ReplacePhoto && other.sourcePath == sourcePath;

  @override
  int get hashCode => sourcePath.hashCode;
}
