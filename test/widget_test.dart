import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/main.dart';

void main() {
  testWidgets('初期画面に活動名の入力内容を表示する', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('あなたの「1分」を決めよう。'), findsOneWidget);
    expect(find.text('何を1分だけする？'), findsOneWidget);
    expect(find.text('決定'), findsOneWidget);
  });

  testWidgets('入力した活動名をTimerScreenへ渡す', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(find.byType(TextField), '筋トレ');
    await tester.tap(find.text('決定'));
    await tester.pumpAndSettle();

    expect(find.text('筋トレ'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('1分だけ。'), findsOneWidget);
  });

  testWidgets('空白だけの活動名にはエラーを表示する', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('決定'));
    await tester.pump();

    expect(find.text('活動名を入力してください。'), findsOneWidget);
  });
}
