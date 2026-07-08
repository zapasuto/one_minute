import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AndroidとiOSの正式platform metadataを維持する', () {
    final androidBuildGradle = File(
      'android/app/build.gradle.kts',
    ).readAsStringSync();
    final androidManifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final mainActivity = File(
      'android/app/src/main/kotlin/com/zapasuto/oneminute/MainActivity.kt',
    ).readAsStringSync();
    final iosProject = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    final iosInfoPlist = File('ios/Runner/Info.plist').readAsStringSync();

    expect(
      androidBuildGradle,
      contains('applicationId = "com.zapasuto.oneminute"'),
    );
    expect(
      androidBuildGradle,
      contains('namespace = "com.zapasuto.oneminute"'),
    );
    expect(androidBuildGradle, isNot(contains('com.example')));
    expect(mainActivity, contains('package com.zapasuto.oneminute'));
    expect(
      File(
        'android/app/src/main/kotlin/com/example/one_minute/MainActivity.kt',
      ).existsSync(),
      isFalse,
    );
    expect(
      RegExp(
        r'PRODUCT_BUNDLE_IDENTIFIER = com\.zapasuto\.oneminute;',
      ).allMatches(iosProject),
      hasLength(3),
    );
    expect(
      RegExp(
        r'PRODUCT_BUNDLE_IDENTIFIER = com\.zapasuto\.oneminute\.RunnerTests;',
      ).allMatches(iosProject),
      hasLength(3),
    );
    expect(iosProject, isNot(contains('com.example')));
    expect(androidManifest, contains('android:label="1分だけ！"'));
    expect(
      iosInfoPlist,
      matches(
        RegExp(
          r'<key>CFBundleIdentifier</key>\s*'
          r'<string>\$\(PRODUCT_BUNDLE_IDENTIFIER\)</string>',
        ),
      ),
    );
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
