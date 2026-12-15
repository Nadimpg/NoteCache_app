import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/core/theme/app_theme.dart';

/// Wraps [child] in a themed app for widget tests.
Widget testApp(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: brightness == Brightness.light ? AppTheme.light : AppTheme.dark,
    home: child,
  );
}

/// Loads Roboto and Material Icons from the Flutter SDK so golden images
/// render real text and icons instead of the test font's boxes.
Future<void> loadAppFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) {
    throw StateError('FLUTTER_ROOT is not set; run tests with `flutter test`.');
  }
  final dir = '$root/bin/cache/artifacts/material_fonts';

  Future<ByteData> read(String file) async =>
      ByteData.sublistView(await File('$dir/$file').readAsBytes());

  final roboto = FontLoader('Roboto');
  for (final weight in ['Light', 'Regular', 'Medium', 'Bold']) {
    roboto.addFont(read('Roboto-$weight.ttf'));
  }
  await roboto.load();

  final icons = FontLoader('MaterialIcons')
    ..addFont(read('MaterialIcons-Regular.otf'));
  await icons.load();
}
