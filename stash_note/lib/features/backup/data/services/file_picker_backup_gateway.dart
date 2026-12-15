import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/logger_service.dart';
import '../../domain/repositories/backup_file_gateway.dart';

/// [BackupFileGateway] using the system file dialogs (Storage Access
/// Framework on Android): no storage permission is needed, and the user
/// chooses where the file goes.
class FilePickerBackupGateway implements BackupFileGateway {
  const FilePickerBackupGateway(this._logger);

  final LoggerService _logger;

  @override
  Future<Result<bool>> saveBackupFile(String path, String fileName) async {
    try {
      // Streamed, so large backups never sit in memory at once.
      final uri = await FilePicker.saveFileFromStream(
        fileName: fileName,
        mimeType: 'application/zip',
        data: File(path).openRead().map(Uint8List.fromList),
      );
      return Success(uri != null);
    } catch (e, s) {
      _logger.error('Saving the backup file failed', e, s);
      return const Err(
        StorageFailure(
          'The backup couldn’t be saved there. Try another place.',
        ),
      );
    }
  }

  @override
  Future<Result<String?>> pickBackupFile() async {
    try {
      final file = await FilePicker.pickFile(dialogTitle: 'Choose a backup');
      if (file == null) return const Success(null);
      final path = file.path;
      if (path == null) {
        return const Err(StorageFailure('That file can’t be opened.'));
      }
      return Success(path);
    } catch (e, s) {
      _logger.error('Picking a backup file failed', e, s);
      return const Err(StorageFailure('That file can’t be opened.'));
    }
  }

  @override
  Future<void> clearPickedFiles() async {
    try {
      await FilePicker.clearTemporaryFiles();
    } catch (e) {
      _logger.warning('Could not clear picked files', e);
    }
  }
}
