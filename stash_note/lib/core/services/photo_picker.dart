import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../error/failures.dart';
import '../error/result.dart';
import 'logger_service.dart';

enum PhotoSource { camera, gallery }

/// Lets the user take or choose a photo. Returns the picked file's path,
/// or `null` if they cancelled.
abstract interface class PhotoPicker {
  Future<Result<String?>> pick(PhotoSource source);

  /// On Android the system may destroy the app while the camera is open;
  /// this returns a photo picked before that happened, if any.
  Future<String?> recoverLostPhoto();
}

/// [PhotoPicker] backed by `image_picker` (system camera and Android photo
/// picker — no storage permission needed). Resizes and compresses
/// natively at pick time.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker(this._logger, [ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final LoggerService _logger;
  final ImagePicker _picker;

  static const double maxDimension = 1600;
  static const int quality = 80;

  @override
  Future<Result<String?>> pick(PhotoSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: maxDimension,
        maxHeight: maxDimension,
        imageQuality: quality,
        requestFullMetadata: false,
      );
      return Success(file?.path);
    } on PlatformException catch (e, s) {
      _logger.error('Photo picker failed', e, s);
      return Err(
        StorageFailure(
          source == PhotoSource.camera
              ? 'The camera couldn’t be opened. Check camera access in '
                    'system settings.'
              : 'Your photos couldn’t be opened. Please try again.',
        ),
      );
    }
  }

  @override
  Future<String?> recoverLostPhoto() async {
    try {
      final response = await _picker.retrieveLostData();
      if (response.isEmpty) return null;
      final path = response.file?.path;
      // The copy may have been cleared from cache since.
      if (path == null || !File(path).existsSync()) return null;
      return path;
    } on PlatformException catch (e) {
      _logger.warning('Could not recover lost photo', e);
      return null;
    }
  }
}
