import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:stash_note/core/services/image_storage_service.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/core/utils/id_generator.dart';

/// Photo storage rooted in a fresh temporary directory.
class TestImages {
  TestImages._(this.root, this.service);

  final Directory root;
  final ImageStorageService service;

  static Future<TestImages> create({IdGenerator? ids}) async {
    final root = await Directory.systemTemp.createTemp('stashnote_test_');
    return TestImages._(
      root,
      ImageStorageService(
        root,
        ids ?? const IdGenerator(),
        const LoggerService(),
      ),
    );
  }

  /// A fake "picked" photo outside app storage.
  Future<String> pickedPhoto([String name = 'picked.jpg']) async {
    final dir = Directory(p.join(root.path, 'picker_cache'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, name));
    await file.writeAsBytes(List.generate(64, (i) => i));
    return file.path;
  }

  /// Relative paths of every file in app photo storage.
  Future<Set<String>> storedPhotos() async {
    final dir = Directory(p.join(root.path, ImageStorageService.itemPhotoDir));
    if (!await dir.exists()) return {};
    return {
      await for (final f in dir.list())
        if (f is File) p.relative(f.path, from: root.path),
    };
  }

  Future<void> dispose() => root.delete(recursive: true);
}
