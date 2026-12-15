import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The privacy policy (content/privacy_policy.dart) promises these. If one
/// of these tests fails, fix the manifest or update the policy.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  test('Android cloud backup is off', () {
    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('the app does not ask for internet access', () {
    expect(manifest, isNot(contains('android.permission.INTERNET')));
  });
}
