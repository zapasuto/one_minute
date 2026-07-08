import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/content/privacy_policy.dart';
import 'package:one_minute/screens/about_screen.dart';
import 'package:one_minute/screens/privacy_policy_screen.dart';

void main() {
  Widget buildScreen(Widget child) {
    return MaterialApp(
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2.0)),
          child: child!,
        );
      },
      home: child,
    );
  }

  testWidgets('このアプリについて画面は小画面とtext scaling 2.0でも表示できる', (tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildScreen(const AboutScreen()));

    expect(tester.takeException(), isNull);
    expect(find.text('このアプリについて'), findsOneWidget);
    expect(find.text('1分だけ！'), findsOneWidget);
    expect(find.text('プライバシーポリシー'), findsOneWidget);
    expect(find.text('Webで開く'), findsOneWidget);

    await tester.ensureVisible(find.text('zapasuto@gmail.com'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('zapasuto@gmail.com'), findsOneWidget);
  });

  testWidgets('公開Privacy Policy linkは正式Uriをlauncherへ渡す', (tester) async {
    Uri? launchedUri;

    await tester.pumpWidget(
      buildScreen(
        AboutScreen(
          launchPrivacyPolicy: (uri) async {
            launchedUri = uri;
            return true;
          },
        ),
      ),
    );

    await tester.ensureVisible(find.text('Webで開く'));
    await tester.tap(find.text('Webで開く'));
    await tester.pump();

    expect(launchedUri, PrivacyPolicyContent.publicUri);
    expect(find.text('プライバシーポリシーを開けませんでした。'), findsNothing);
  });

  testWidgets('公開Privacy Policy linkの起動失敗時は静かなerrorを表示する', (tester) async {
    await tester.pumpWidget(
      buildScreen(
        AboutScreen(
          launchPrivacyPolicy: (uri) async {
            return false;
          },
        ),
      ),
    );

    await tester.ensureVisible(find.text('Webで開く'));
    await tester.tap(find.text('Webで開く'));
    await tester.pump();

    expect(find.text('プライバシーポリシーを開けませんでした。'), findsOneWidget);
  });

  testWidgets('公開Privacy Policy linkの起動失敗後もlocal Policyを開ける', (tester) async {
    await tester.pumpWidget(
      buildScreen(
        AboutScreen(
          launchPrivacyPolicy: (uri) async {
            return false;
          },
        ),
      ),
    );

    await tester.ensureVisible(find.text('Webで開く'));
    await tester.tap(find.text('Webで開く'));
    await tester.pump();
    expect(find.text('プライバシーポリシーを開けませんでした。'), findsOneWidget);

    await tester.ensureVisible(find.text('プライバシーポリシー'));
    await tester.tap(find.text('プライバシーポリシー'));
    await tester.pumpAndSettle();

    expect(find.textContaining('利用者のプライバシーを大切にします'), findsOneWidget);
  });

  testWidgets('公開Privacy Policy linkの高速連打でもlauncher呼び出しは1回だけ', (tester) async {
    final launchCompleter = Completer<bool>();
    var launchCalls = 0;

    await tester.pumpWidget(
      buildScreen(
        AboutScreen(
          launchPrivacyPolicy: (uri) {
            launchCalls++;
            return launchCompleter.future;
          },
        ),
      ),
    );

    await tester.ensureVisible(find.text('Webで開く'));
    await tester.pump();
    final tapLocation = tester.getCenter(find.text('Webで開く'));

    await tester.tapAt(tapLocation);
    await tester.tapAt(tapLocation);
    await tester.pump();

    expect(launchCalls, 1);

    launchCompleter.complete(true);
    await tester.pumpAndSettle();

    expect(find.text('プライバシーポリシーを開けませんでした。'), findsNothing);
  });

  testWidgets('Privacy Policy画面は末尾までスクロールできる', (tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildScreen(const PrivacyPolicyScreen()));

    expect(tester.takeException(), isNull);
    expect(find.text('プライバシーポリシー'), findsOneWidget);
    expect(find.textContaining('利用者のプライバシーを大切にします'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('制定日: 2026年7月8日'),
      500,
      scrollable: find.byType(Scrollable),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('zapasuto@gmail.com'), findsOneWidget);
    expect(find.text('制定日: 2026年7月8日'), findsOneWidget);
  });
}
