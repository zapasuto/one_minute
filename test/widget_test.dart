import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/main.dart';
import 'package:one_minute/models/activity.dart';

void main() {
  testWidgets('保存済みActivityがない場合は入力画面を表示する', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('あなたの「1分」を決めよう。'), findsOneWidget);
    expect(find.text('何を1分だけする？'), findsOneWidget);
    expect(find.text('決定'), findsOneWidget);
  });

  testWidgets('trimしたActivityを保存してTimerScreenへ進む', (WidgetTester tester) async {
    Activity? savedActivity;

    await tester.pumpWidget(
      MyApp(
        saveActivity: (activity) async {
          savedActivity = activity;
        },
      ),
    );

    await tester.enterText(find.byType(TextField), '   筋トレ   ');
    await tester.tap(find.text('決定'));
    await tester.pumpAndSettle();

    expect(savedActivity?.name, '筋トレ');
    expect(find.text('筋トレ'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('1分だけ。'), findsOneWidget);
  });

  testWidgets('空白だけの活動名では保存しない', (WidgetTester tester) async {
    var saveCallCount = 0;

    await tester.pumpWidget(
      MyApp(
        saveActivity: (activity) async {
          saveCallCount++;
        },
      ),
    );

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('決定'));
    await tester.pump();

    expect(saveCallCount, 0);
    expect(find.text('活動名を入力してください。'), findsOneWidget);
  });

  testWidgets('保存済みActivityがある場合はTimerScreenを表示する', (
    WidgetTester tester,
  ) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(MyApp(activity: activity));

    expect(find.text('あなたの「1分」を決めよう。'), findsNothing);
    expect(find.text('読書'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('1分だけ。'), findsOneWidget);
  });

  testWidgets('Activityの保存失敗時は入力画面にエラーを表示する', (WidgetTester tester) async {
    await tester.pumpWidget(
      MyApp(
        saveActivity: (activity) async {
          throw Exception('save failed');
        },
      ),
    );

    await tester.enterText(find.byType(TextField), '英語');
    await tester.tap(find.text('決定'));
    await tester.pump();

    expect(find.text('活動を保存できませんでした。もう一度お試しください。'), findsOneWidget);
    expect(find.text('1:00'), findsNothing);
  });
}
