import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/core/services/picker_cache_cleaner.dart';

void main() {
  late Directory cache;
  final now = DateTime(2026, 12, 15, 12);
  final old = now.subtract(const Duration(days: 2));
  final recent = now.subtract(const Duration(hours: 2));

  const uuid = '6cd97357-723d-4bea-ba25-e7163bfa0f09';

  setUp(() async => cache = await Directory.systemTemp.createTemp('cache'));
  tearDown(() => cache.delete(recursive: true));

  File file(String relative, DateTime modified) {
    final f = File(p.join(cache.path, relative))
      ..createSync(recursive: true)
      ..writeAsBytesSync([1, 2, 3])
      ..setLastModifiedSync(modified);
    return f;
  }

  Directory dir(String name, DateTime modified) {
    final d = Directory(p.join(cache.path, name))..createSync();
    file('$name/1000000029.png', modified);
    // Directory mtime changes when a file is added; set it last.
    Process.runSync('touch', [
      '-t',
      '${modified.year}${_twoDigits(modified.month)}${_twoDigits(modified.day)}'
          '${_twoDigits(modified.hour)}${_twoDigits(modified.minute)}',
      d.path,
    ]);
    return d;
  }

  PickerCacheCleaner cleaner() =>
      PickerCacheCleaner(const LoggerService(), now: () => now);

  test('removes old image_picker copies of every kind', () async {
    final scaled = file('scaled_1000000029.png', old);
    final camera = file('${uuid}123456789.jpg', old);
    final galleryCopy = dir(uuid, old);

    expect(await cleaner().sweep(cache), 3);
    expect(scaled.existsSync(), isFalse);
    expect(camera.existsSync(), isFalse);
    expect(galleryCopy.existsSync(), isFalse);
  });

  test(
    'keeps recent copies (a pick in progress or a photo to recover)',
    () async {
      final scaled = file('scaled_1000000030.jpg', recent);
      final galleryCopy = dir('0f3f1b2a-1111-4bea-ba25-e7163bfa0f09', recent);

      expect(await cleaner().sweep(cache), 0);
      expect(scaled.existsSync(), isTrue);
      expect(galleryCopy.existsSync(), isTrue);
    },
  );

  test('never touches other apps’ or features’ cache files', () async {
    final keep = [
      file('file_picker/backup.zip', old), // picked backup (file_picker)
      file('backups/StashNote-backup.zip', old), // export temp
      file('restore-abc/images/a.jpg', old), // restore staging
      file('notes.png', old), // not a picker name
      file('scaled_notes.txt', old), // not an image
    ];

    expect(await cleaner().sweep(cache), 0);
    for (final f in keep) {
      expect(f.existsSync(), isTrue, reason: f.path);
    }
  });

  test('a missing cache directory is fine', () async {
    final gone = Directory(p.join(cache.path, 'nope'));
    expect(await cleaner().sweep(gone), 0);
  });
}

String _twoDigits(int n) => n.toString().padLeft(2, '0');
