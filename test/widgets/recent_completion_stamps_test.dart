import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/widgets/recent_completion_stamps.dart';

void main() {
  Widget buildStamps({
    required DateTime today,
    Set<DateTime> completedOneMinuteDates = const {},
    Set<DateTime> comebackDates = const {},
  }) {
    return MaterialApp(
      home: Scaffold(
        body: RecentCompletionStamps(
          completedOneMinuteDates: completedOneMinuteDates,
          comebackDates: comebackDates,
          today: today,
        ),
      ),
    );
  }

  testWidgets('今日を含む直近7日を古い日から表示する', (tester) async {
    await tester.pumpWidget(buildStamps(today: DateTime(2026, 7, 7)));

    for (var day = 1; day <= 7; day++) {
      expect(find.text('$day'), findsOneWidget);
    }

    final dayTexts = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data)
        .where(
          (text) => const {'1', '2', '3', '4', '5', '6', '7'}.contains(text),
        )
        .toList();
    expect(dayTexts, ['1', '2', '3', '4', '5', '6', '7']);
  });

  testWidgets('達成した3日だけにスタンプを表示する', (tester) async {
    await tester.pumpWidget(
      buildStamps(
        today: DateTime(2026, 7, 7),
        completedOneMinuteDates: {
          DateTime(2026, 7, 1),
          DateTime(2026, 7, 3),
          DateTime(2026, 7, 7),
        },
      ),
    );

    expect(find.byKey(RecentCompletionStamps.stampKey), findsNWidgets(3));
  });

  testWidgets('未達成日に否定的な表示をしない', (tester) async {
    await tester.pumpWidget(buildStamps(today: DateTime(2026, 7, 7)));

    expect(find.text('×'), findsNothing);
    expect(find.text('未達成'), findsNothing);
    expect(find.text('失敗'), findsNothing);
    expect(find.byKey(RecentCompletionStamps.stampKey), findsNothing);
  });

  testWidgets('復帰日でも1分未達成ならスタンプを表示しない', (tester) async {
    await tester.pumpWidget(
      buildStamps(
        today: DateTime(2026, 7, 7),
        comebackDates: {DateTime(2026, 7, 7)},
      ),
    );

    expect(find.byKey(RecentCompletionStamps.stampKey), findsNothing);
    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsNothing);
  });

  testWidgets('通常達成日には通常のチェックスタンプを表示する', (tester) async {
    await tester.pumpWidget(
      buildStamps(
        today: DateTime(2026, 7, 7),
        completedOneMinuteDates: {DateTime(2026, 7, 7)},
      ),
    );

    expect(find.byKey(RecentCompletionStamps.normalStampKey), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsNothing);
  });

  testWidgets('1分達成かつ復帰日には復帰スタンプを優先する', (tester) async {
    await tester.pumpWidget(
      buildStamps(
        today: DateTime(2026, 7, 7),
        completedOneMinuteDates: {DateTime(2026, 7, 7)},
        comebackDates: {DateTime(2026, 7, 7)},
      ),
    );

    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.normalStampKey), findsNothing);
    expect(find.byIcon(Icons.replay_rounded), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);
  });

  testWidgets('月をまたいでも直近7日を古い日から表示する', (tester) async {
    await tester.pumpWidget(buildStamps(today: DateTime(2026, 7, 3)));

    final expectedDays = ['27', '28', '29', '30', '1', '2', '3'];
    final dayTexts = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data)
        .where(expectedDays.contains)
        .toList();

    expect(dayTexts, expectedDays);
  });
}
