import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/models/activity.dart';
import 'package:one_minute/models/notification_settings.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/screens/activity_edit_screen.dart';
import 'package:one_minute/screens/notification_settings_screen.dart';
import 'package:one_minute/screens/timer_screen.dart';

void main() {
  final activity = Activity(
    id: 'temporary-activity',
    name: '読書',
    createdAt: DateTime(2026, 7, 7),
    updatedAt: DateTime(2026, 7, 7),
    isActive: true,
  );

  void useSmallViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget scaledApp(Widget home) {
    return MaterialApp(
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        );
      },
      home: home,
    );
  }

  testWidgets('Activity入力・編集は小画面と文字倍率2.0でも操作できる', (tester) async {
    useSmallViewport(tester);

    await tester.pumpWidget(scaledApp(const ActivityEditScreen()));

    expect(tester.takeException(), isNull);
    expect(find.text('何を1分だけする？'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    await tester.ensureVisible(find.text('決定'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Timer主要4状態は小画面と文字倍率2.0でも読んで操作できる', (tester) async {
    useSmallViewport(tester);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final states = <TimerScreen>[
      TimerScreen(
        key: const ValueKey('ready'),
        activity: activity,
        completedOneMinuteDates: {today},
        comebackDates: {today},
        isComeback: true,
        monthlyExceededDuration: const Duration(hours: 1, minutes: 2),
        summaryMonth: now,
      ),
      TimerScreen(
        key: const ValueKey('countdown'),
        activity: activity,
        initialSession: Session(
          id: 'countdown',
          activityId: activity.id,
          startedAt: now.subtract(const Duration(seconds: 10)),
          endedAt: null,
        ),
      ),
      TimerScreen(
        key: const ValueKey('count-up'),
        activity: activity,
        initialSession: Session(
          id: 'count-up',
          activityId: activity.id,
          startedAt: now.subtract(const Duration(seconds: 61)),
          endedAt: null,
        ),
      ),
      TimerScreen(
        key: const ValueKey('result'),
        activity: activity,
        initialSession: Session(
          id: 'result',
          activityId: activity.id,
          startedAt: DateTime(2026, 7, 7, 10),
          endedAt: DateTime(2026, 7, 7, 10, 3, 24),
        ),
      ),
    ];
    final actions = ['はじめる', '終了', '終了', 'おわる'];

    for (var index = 0; index < states.length; index++) {
      await tester.pumpWidget(scaledApp(states[index]));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text(actions[index]), findsOneWidget);
      await tester.ensureVisible(find.text(actions[index]));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('通知設定は小画面と文字倍率2.0でも崩れない', (tester) async {
    useSmallViewport(tester);

    await tester.pumpWidget(
      scaledApp(
        NotificationSettingsScreen(
          initialSettings: const NotificationSettings(
            enabled: true,
            hour: 21,
            minute: 0,
          ),
          initialSyncFailed: true,
          requestPermission: () async => true,
          scheduleDaily: (_) async {},
          cancelDaily: () async {},
          saveSettings: (_) async {},
          onSettingsChanged: (_) {},
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('通知を受け取る'), findsOneWidget);
    await tester.ensureVisible(find.text('21:00'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
