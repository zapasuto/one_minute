import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/screens/history_screen.dart';

void main() {
  Session endedSession({
    required String id,
    required DateTime startedAt,
    required Duration duration,
  }) {
    return Session(
      id: id,
      activityId: 'activity-1',
      startedAt: startedAt,
      endedAt: startedAt.add(duration),
    );
  }

  Widget buildScreen({
    required List<Session> sessions,
    required DateTime today,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    return MaterialApp(
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        );
      },
      home: HistoryScreen(sessions: sessions, today: today),
    );
  }

  Finder previousButton() {
    return find.widgetWithIcon(IconButton, Icons.chevron_left);
  }

  Finder nextButton() {
    return find.widgetWithIcon(IconButton, Icons.chevron_right);
  }

  testWidgets('基本表示としてtitle、現在月、曜日、日付を表示する', (tester) async {
    await tester.pumpWidget(
      buildScreen(sessions: const [], today: DateTime(2026, 7, 10)),
    );

    expect(find.text('これまで'), findsOneWidget);
    expect(find.text('2026年7月'), findsOneWidget);
    for (final weekday in ['月', '火', '水', '木', '金', '土', '日']) {
      expect(find.text(weekday), findsOneWidget);
    }
    expect(find.text('1'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
  });

  testWidgets('達成、復帰、blankをcalendar stateに合わせて表示する', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 59),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 2, 10),
          duration: const Duration(seconds: 60),
        ),
        endedSession(
          id: 'session-3',
          startedAt: DateTime(2026, 7, 4, 10),
          duration: const Duration(seconds: 61),
        ),
        endedSession(
          id: 'session-4',
          startedAt: DateTime(2026, 7, 5, 8),
          duration: const Duration(seconds: 42),
        ),
        endedSession(
          id: 'session-5',
          startedAt: DateTime(2026, 7, 5, 20),
          duration: const Duration(seconds: 75),
        ),
        endedSession(
          id: 'session-6',
          startedAt: DateTime(2026, 7, 7, 10),
          duration: const Duration(seconds: 10),
        ),
      ];

      await tester.pumpWidget(
        buildScreen(sessions: sessions, today: DateTime(2026, 7, 10)),
      );

      expect(find.bySemanticsLabel('7月1日、1分達成'), findsNothing);
      expect(find.bySemanticsLabel('7月2日、1分達成'), findsOneWidget);
      expect(find.bySemanticsLabel('7月4日、おかえり。'), findsOneWidget);
      expect(find.bySemanticsLabel('7月5日、1分達成'), findsOneWidget);
      expect(find.bySemanticsLabel('7月7日、おかえり。'), findsNothing);
      expect(find.text('×'), findsNothing);
      expect(find.text('未達成'), findsNothing);
      expect(find.text('失敗'), findsNothing);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('月移動はearliest monthからcurrent monthまでに制限する', (tester) async {
    final sessions = [
      endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 5, 20, 10),
        duration: const Duration(seconds: 60),
      ),
      endedSession(
        id: 'session-2',
        startedAt: DateTime(2026, 7, 2, 10),
        duration: const Duration(seconds: 60),
      ),
    ];

    await tester.pumpWidget(
      buildScreen(sessions: sessions, today: DateTime(2026, 7, 10)),
    );

    expect(find.text('2026年7月'), findsOneWidget);
    expect(tester.widget<IconButton>(previousButton()).onPressed, isNotNull);
    expect(tester.widget<IconButton>(nextButton()).onPressed, isNull);

    await tester.tap(previousButton());
    await tester.pump();
    expect(find.text('2026年6月'), findsOneWidget);
    expect(tester.widget<IconButton>(previousButton()).onPressed, isNotNull);
    expect(tester.widget<IconButton>(nextButton()).onPressed, isNotNull);

    await tester.tap(previousButton());
    await tester.pump();
    expect(find.text('2026年5月'), findsOneWidget);
    expect(tester.widget<IconButton>(previousButton()).onPressed, isNull);
    expect(tester.widget<IconButton>(nextButton()).onPressed, isNotNull);

    await tester.tap(nextButton());
    await tester.pump();
    expect(find.text('2026年6月'), findsOneWidget);

    await tester.tap(nextButton());
    await tester.pump();
    expect(find.text('2026年7月'), findsOneWidget);
    expect(tester.widget<IconButton>(nextButton()).onPressed, isNull);
  });

  testWidgets('履歴0件でも現在月を表示し月間summaryは表示しない', (tester) async {
    await tester.pumpWidget(
      buildScreen(sessions: const [], today: DateTime(2026, 7, 10)),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('2026年7月'), findsOneWidget);
    expect(tester.widget<IconButton>(previousButton()).onPressed, isNull);
    expect(tester.widget<IconButton>(nextButton()).onPressed, isNull);
    expect(find.textContaining('続けました。'), findsNothing);
    expect(find.text('まだ記録がありません。'), findsNothing);
  });

  testWidgets('表示中monthの1分の先summaryを表示し0秒なら隠す', (tester) async {
    final sessions = [
      endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 6, 10, 10),
        duration: const Duration(minutes: 5),
      ),
      endedSession(
        id: 'session-2',
        startedAt: DateTime(2026, 7, 2, 10),
        duration: const Duration(seconds: 61),
      ),
    ];

    await tester.pumpWidget(
      buildScreen(sessions: sessions, today: DateTime(2026, 7, 10)),
    );

    expect(find.text('「1分だけ」のつもりで、1秒続けました。'), findsOneWidget);

    await tester.tap(previousButton());
    await tester.pump();
    expect(find.text('2026年6月'), findsOneWidget);
    expect(find.text('「1分だけ」のつもりで、4分続けました。'), findsOneWidget);
    expect(tester.widget<IconButton>(previousButton()).onPressed, isNull);
  });

  testWidgets('日付またぎSessionは開始月の開始日に表示する', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 31, 23, 59),
          duration: const Duration(minutes: 3),
        ),
      ];

      await tester.pumpWidget(
        buildScreen(sessions: sessions, today: DateTime(2026, 8, 2)),
      );

      expect(find.text('2026年8月'), findsOneWidget);
      expect(find.bySemanticsLabel('8月1日、1分達成'), findsNothing);

      await tester.tap(previousButton());
      await tester.pump();
      expect(find.text('2026年7月'), findsOneWidget);
      expect(find.bySemanticsLabel('7月31日、1分達成'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('未来日の達成と復帰はstampとして表示しない', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 60),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 10, 10),
          duration: const Duration(seconds: 60),
        ),
      ];

      await tester.pumpWidget(
        buildScreen(sessions: sessions, today: DateTime(2026, 7, 9)),
      );

      expect(find.bySemanticsLabel('7月10日、1分達成'), findsNothing);
      expect(find.bySemanticsLabel('7月10日、おかえり。'), findsNothing);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('previousとnext controlにtooltipを設定する', (tester) async {
    await tester.pumpWidget(
      buildScreen(sessions: const [], today: DateTime(2026, 7, 10)),
    );

    expect(find.byTooltip('前の月'), findsOneWidget);
    expect(find.byTooltip('次の月'), findsOneWidget);
  });

  testWidgets('600x400の小画面でも6行monthをscrollして確認できる', (tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sessions = [
      endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 20, 10),
        duration: const Duration(seconds: 60),
      ),
      endedSession(
        id: 'session-2',
        startedAt: DateTime(2026, 8, 31, 10),
        duration: const Duration(minutes: 5),
      ),
    ];
    const summary = '「1分だけ」のつもりで、4分続けました。';

    await tester.pumpWidget(
      buildScreen(sessions: sessions, today: DateTime(2026, 8, 31)),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('2026年8月'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    expect(tester.widget<IconButton>(previousButton()).onPressed, isNotNull);

    await tester.scrollUntilVisible(
      find.text(summary),
      100,
      scrollable: find.byType(Scrollable),
    );
    expect(tester.takeException(), isNull);
    expect(find.text(summary), findsOneWidget);
  });

  testWidgets('text scaling 2.0でもmonth操作とsummary確認ができる', (tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sessions = [
      endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 20, 10),
        duration: const Duration(minutes: 5),
      ),
      endedSession(
        id: 'session-2',
        startedAt: DateTime(2026, 8, 31, 10),
        duration: const Duration(minutes: 3),
      ),
    ];
    const summary = '「1分だけ」のつもりで、2分続けました。';

    await tester.pumpWidget(
      buildScreen(
        sessions: sessions,
        today: DateTime(2026, 8, 31),
        textScaler: const TextScaler.linear(2),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('2026年8月'), findsOneWidget);

    await tester.ensureVisible(previousButton());
    await tester.tap(previousButton());
    await tester.pump();
    expect(find.text('2026年7月'), findsOneWidget);

    await tester.tap(nextButton());
    await tester.pump();
    expect(find.text('2026年8月'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text(summary),
      100,
      scrollable: find.byType(Scrollable),
    );
    expect(tester.takeException(), isNull);
    expect(find.text(summary), findsOneWidget);
  });
}
