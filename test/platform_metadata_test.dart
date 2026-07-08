import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AndroidとiOSの表示名が正式名称になっている', () {
    final androidManifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final iosInfoPlist = File('ios/Runner/Info.plist').readAsStringSync();

    expect(androidManifest, contains('android:label="1分だけ！"'));
    expect(
      iosInfoPlist,
      matches(
        RegExp(r'<key>CFBundleDisplayName</key>\s*<string>1分だけ！</string>'),
      ),
    );
    expect(
      iosInfoPlist,
      matches(RegExp(r'<key>CFBundleName</key>\s*<string>1分だけ！</string>')),
    );
  });
}
