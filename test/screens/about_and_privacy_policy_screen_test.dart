import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

    await tester.ensureVisible(find.text('zapasuto@gmail.com'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('zapasuto@gmail.com'), findsOneWidget);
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
