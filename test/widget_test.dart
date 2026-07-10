import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/main.dart';
import 'package:one_minute/models/activity.dart';
import 'package:one_minute/models/notification_settings.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/screens/timer_screen.dart';
import 'package:one_minute/utils/duration_formatter.dart';
import 'package:one_minute/widgets/recent_completion_stamps.dart';

void main() {
  Finder menuButton() {
    return find.byTooltip('メニュー');
  }

  Finder timerPhaseSwitcher() {
    return find.byKey(const Key('timer-phase-switcher'));
  }

  Key? timerPhaseKey(WidgetTester tester) {
    return tester.widget<AnimatedSwitcher>(timerPhaseSwitcher()).child?.key;
  }

  Finder timerPhase(String phaseName) {
    return find.byKey(ValueKey<String>('timer-phase-$phaseName'));
  }

  Future<void> openMenu(WidgetTester tester) async {
    expect(menuButton(), findsOneWidget);
    await tester.tap(menuButton());
    await tester.pumpAndSettle();
    expect(find.text('メニュー'), findsOneWidget);
  }

  Future<void> tapMenuRow(WidgetTester tester, String label) async {
    final finder = find.text(label);
    await tester.ensureVisible(finder);
    await tester.pump();
    expect(finder, findsOneWidget);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapMenuRowTwice(WidgetTester tester, String label) async {
    final finder = find.text(label);
    await tester.ensureVisible(finder);
    await tester.pump();
    expect(finder, findsOneWidget);

    final tapLocation = tester.getCenter(finder);
    await tester.tapAt(tapLocation);
    await tester.tapAt(tapLocation);
    await tester.pumpAndSettle();
  }

  Future<void> tapReadyMenuTwice(WidgetTester tester) async {
    final finder = menuButton();
    expect(finder, findsOneWidget);
    final tapLocation = tester.getCenter(finder);
    await tester.tapAt(tapLocation);
    await tester.tapAt(tapLocation);
    await tester.pumpAndSettle();
  }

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

  testWidgets('開始前画面は右上メニューiconを表示しdirect actionを表示しない', (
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

    expect(menuButton(), findsOneWidget);
    expect(find.byIcon(Icons.more_horiz_rounded), findsOneWidget);
    expect(find.text('活動を変更'), findsNothing);
    expect(find.text('通知を設定'), findsNothing);
    expect(find.text('このアプリについて'), findsNothing);
    expect(find.text('はじめる'), findsOneWidget);

    final menuRect = tester.getRect(menuButton());
    final screenSize = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(menuRect.center.dx, greaterThan(screenSize.width * 0.8));
    expect(menuRect.center.dy, lessThan(screenSize.height * 0.2));
  });

  testWidgets('今日達成済みの開始前画面にもメニューiconがあり開始は有効', (WidgetTester tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(activity: activity, completedOneMinuteDates: {today}),
    );

    expect(menuButton(), findsOneWidget);
    expect(find.text('今日の1分は、もうできてる。'), findsOneWidget);
    expect(find.text('もう1分だけ。'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    expect(find.text('活動を変更'), findsNothing);
    expect(find.text('通知を設定'), findsNothing);
    expect(find.text('このアプリについて'), findsNothing);
  });

  testWidgets('メニューは正式順序で4項目と現在Activity名を表示する', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(MyApp(activity: activity));
    await openMenu(tester);

    expect(find.text('メニュー'), findsOneWidget);
    expect(find.text('これまで'), findsOneWidget);
    expect(find.text('活動'), findsOneWidget);
    expect(find.text('読書'), findsOneWidget);
    expect(find.text('通知'), findsOneWidget);
    expect(find.text('このアプリについて'), findsOneWidget);

    expect(
      tester.getTopLeft(find.text('これまで')).dy,
      lessThan(tester.getTopLeft(find.text('活動')).dy),
    );
    expect(
      tester.getTopLeft(find.text('活動')).dy,
      lessThan(tester.getTopLeft(find.text('通知')).dy),
    );
    expect(
      tester.getTopLeft(find.text('通知')).dy,
      lessThan(tester.getTopLeft(find.text('このアプリについて')).dy),
    );
  });

  testWidgets('メニューからTimerScreenの履歴をHistoryScreenへ渡す', (tester) async {
    final now = DateTime.now();
    final previousMonthSession = Session(
      id: 'previous-month-session',
      activityId: 'temporary-activity',
      startedAt: DateTime(now.year, now.month - 1, 10, 9),
      endedAt: DateTime(now.year, now.month - 1, 10, 9, 5),
    );
    final previousMonth = previousMonthSession.recordDate;
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(activity: activity, sessionHistory: [previousMonthSession]),
    );
    await openMenu(tester);
    await tapMenuRow(tester, 'これまで');

    expect(find.text('これまで'), findsOneWidget);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
    await tester.pump();

    expect(
      find.text('${previousMonth.year}年${previousMonth.month}月'),
      findsOneWidget,
    );
    expect(find.text('「1分だけ」のつもりで、4分続けました。'), findsOneWidget);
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

  testWidgets('既存Activityの名前を変更してTimerScreenへ戻る', (WidgetTester tester) async {
    final now = DateTime.now();
    final previousDay = DateTime(now.year, now.month, now.day - 1);
    final createdAt = DateTime(2026, 7, 1, 9);
    final previousUpdatedAt = DateTime(2026, 7, 2, 10);
    final existingActivity = Activity(
      id: 'temporary-activity',
      name: '筋トレ',
      createdAt: createdAt,
      updatedAt: previousUpdatedAt,
      isActive: true,
    );
    Activity? savedActivity;

    await tester.pumpWidget(
      MyApp(
        activity: existingActivity,
        completedOneMinuteDates: {previousDay},
        comebackDates: {previousDay},
        isComeback: true,
        monthlyExceededDuration: const Duration(minutes: 5, seconds: 40),
        summaryMonth: now,
        notificationSettings: const NotificationSettings(
          enabled: true,
          hour: 6,
          minute: 45,
        ),
        saveActivity: (activity) async {
          savedActivity = activity;
        },
      ),
    );

    expect(find.text('活動を変更'), findsNothing);
    await openMenu(tester);
    expect(find.text('活動'), findsOneWidget);
    expect(find.text('筋トレ'), findsOneWidget);
    await tapMenuRow(tester, '活動');

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.controller?.text, '筋トレ');

    await tester.enterText(find.byType(TextField), '読書');
    await tester.tap(find.text('決定'));
    await tester.pumpAndSettle();

    expect(savedActivity?.id, existingActivity.id);
    expect(savedActivity?.name, '読書');
    expect(savedActivity?.createdAt, existingActivity.createdAt);
    expect(
      savedActivity?.updatedAt.isBefore(existingActivity.updatedAt),
      isFalse,
    );
    expect(savedActivity?.isActive, existingActivity.isActive);
    expect(find.text('メニュー'), findsOneWidget);
    expect(find.text('読書'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('読書'), findsOneWidget);
    expect(find.text('おかえり。'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('1分だけ。'), findsOneWidget);
    expect(find.text('「1分だけ」のつもりで、今月5分40秒続けました。'), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsOneWidget);

    await openMenu(tester);
    await tapMenuRow(tester, '通知');
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.text('06:45'), findsOneWidget);
  });

  testWidgets('Activity編集を保存せず戻ると同じready画面へ戻る', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(MyApp(activity: activity));
    await openMenu(tester);
    await tapMenuRow(tester, '活動');
    expect(find.text('何を1分だけする？'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('メニュー'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('読書'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('はじめる'), findsOneWidget);
  });

  testWidgets('Activity保存中は戻る操作と多重保存を受け付けない', (tester) async {
    final saveCompleter = Completer<void>();
    var saveCalls = 0;
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        saveActivity: (_) {
          saveCalls++;
          return saveCompleter.future;
        },
      ),
    );
    await openMenu(tester);
    await tapMenuRow(tester, '活動');
    await tester.enterText(find.byType(TextField), '英語');
    await tester.tap(find.text('決定'));
    await tester.tap(find.text('決定'));
    await tester.pump();

    expect(saveCalls, 1);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    await tester.pageBack();
    await tester.pump();
    expect(find.text('何を1分だけする？'), findsOneWidget);

    saveCompleter.complete();
    await tester.pumpAndSettle();
    expect(find.text('英語'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1:00'), findsOneWidget);
  });

  testWidgets('readyの画面遷移を高速連打しても二重pushしない', (tester) async {
    final now = DateTime.now();
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(MyApp(activity: activity));
    await tapReadyMenuTwice(tester);
    expect(find.text('メニュー'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1:00'), findsOneWidget);

    await openMenu(tester);
    await tapMenuRowTwice(tester, 'これまで');
    expect(find.text('${now.year}年${now.month}月'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('メニュー'), findsOneWidget);

    await tapMenuRowTwice(tester, '通知');
    expect(find.text('通知を受け取る'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('メニュー'), findsOneWidget);

    await tapMenuRowTwice(tester, '活動');
    expect(find.text('何を1分だけする？'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('メニュー'), findsOneWidget);

    await tapMenuRowTwice(tester, 'このアプリについて');
    expect(find.text('zapasuto@gmail.com'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('メニュー'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1:00'), findsOneWidget);
  });

  testWidgets('開始前画面からこのアプリについてとPrivacy Policyへ進んで戻れる', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(MyApp(activity: activity));

    expect(find.text('このアプリについて'), findsNothing);
    await openMenu(tester);
    await tapMenuRow(tester, 'このアプリについて');

    expect(find.text('1分だけ！'), findsWidgets);
    expect(find.text('プライバシーポリシー'), findsOneWidget);
    expect(find.text('Webで開く'), findsOneWidget);
    expect(find.text('お問い合わせ'), findsOneWidget);
    expect(find.text('zapasuto@gmail.com'), findsOneWidget);

    await tester.tap(find.text('プライバシーポリシー'));
    await tester.pumpAndSettle();

    expect(find.textContaining('利用者のプライバシーを大切にします'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('運営者のサーバー'),
      200,
      scrollable: find.byType(Scrollable),
    );
    expect(find.textContaining('運営者のサーバー'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('お問い合わせ'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('読書'), findsOneWidget);
    expect(find.text('メニュー'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('読書'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
  });

  testWidgets('開始前画面から通知設定へ進み戻ると開始前画面を維持する', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(MyApp(activity: activity));

    expect(find.text('通知を設定'), findsNothing);
    await openMenu(tester);
    await tapMenuRow(tester, '通知');

    expect(find.text('通知を受け取る'), findsOneWidget);
    expect(find.text('21:00'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('メニュー'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('読書'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
  });

  testWidgets('通知再同期失敗はready画面を壊さず通知設定画面内で示す', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        notificationSettings: const NotificationSettings(
          enabled: true,
          hour: 21,
          minute: 0,
        ),
        notificationSyncFailed: true,
      ),
    );

    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('通知設定を変更できませんでした。もう一度お試しください。'), findsNothing);

    await openMenu(tester);
    await tapMenuRow(tester, '通知');
    expect(find.text('通知設定を変更できませんでした。もう一度お試しください。'), findsOneWidget);
  });

  testWidgets('runningとresult画面には補助導線を表示しない', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final session = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: DateTime.now().subtract(const Duration(seconds: 10)),
      endedAt: null,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        runningSession: session,
        saveSessionHistory: (_) async {},
        clearRunningSession: () async {},
      ),
    );

    expect(menuButton(), findsNothing);
    expect(find.text('活動を変更'), findsNothing);
    expect(find.text('通知を設定'), findsNothing);
    expect(find.text('このアプリについて'), findsNothing);
    await tester.tap(find.text('終了'));
    await tester.pump();
    expect(find.text('おわる'), findsOneWidget);
    expect(menuButton(), findsNothing);
    expect(find.text('活動を変更'), findsNothing);
    expect(find.text('通知を設定'), findsNothing);
    expect(find.text('このアプリについて'), findsNothing);
  });

  testWidgets('小さい表示領域でも開始前画面をスクロールして確認できる', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        completedOneMinuteDates: {today},
        comebackDates: {today},
        isComeback: true,
        monthlyExceededDuration: const Duration(hours: 1, minutes: 2),
        summaryMonth: now,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(menuButton(), findsOneWidget);
    final menuRect = tester.getRect(menuButton());
    expect(menuRect.right, greaterThan(500));
    expect(menuRect.top, lessThan(100));
    await tester.tap(menuButton());
    await tester.pumpAndSettle();
    expect(find.text('メニュー'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.maxScrollExtent, greaterThan(0));

    await tester.scrollUntilVisible(
      find.text('「1分だけ」のつもりで、今月1時間2分続けました。'),
      100,
      scrollable: find.byType(Scrollable),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('活動を変更'), findsNothing);
    expect(find.text('通知を設定'), findsNothing);
    expect(find.text('このアプリについて'), findsNothing);
    expect(find.text('「1分だけ」のつもりで、今月1時間2分続けました。'), findsOneWidget);
  });

  testWidgets('text scaling 2.0でもready menuとMenuを操作できる', (tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final activity = Activity(
      id: 'temporary-activity',
      name: 'とても長い活動名でも静かに表示する読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          );
        },
        home: TimerScreen(activity: activity),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(menuButton(), findsOneWidget);
    await tester.tap(menuButton());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('メニュー'), findsOneWidget);
    expect(find.text('これまで'), findsOneWidget);
    expect(find.text('活動'), findsOneWidget);
    expect(find.text('通知'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('このアプリについて'),
      100,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('このアプリについて'), findsOneWidget);
  });

  testWidgets('Timer phase motionは短いfadeのみでreduced motionを尊重する', (
    tester,
  ) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(MaterialApp(home: TimerScreen(activity: activity)));

    final normalSwitcher = tester.widget<AnimatedSwitcher>(
      timerPhaseSwitcher(),
    );
    expect(normalSwitcher.duration, const Duration(milliseconds: 180));
    expect(normalSwitcher.switchInCurve, Curves.easeOut);
    expect(normalSwitcher.switchOutCurve, Curves.easeOut);
    expect(
      normalSwitcher.transitionBuilder(
        const Text('phase'),
        const AlwaysStoppedAnimation<double>(1),
      ),
      isA<FadeTransition>(),
    );

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          );
        },
        home: TimerScreen(activity: activity),
      ),
    );

    expect(
      tester.widget<AnimatedSwitcher>(timerPhaseSwitcher()).duration,
      Duration.zero,
    );
  });

  testWidgets('Timer phase transition中は旧phaseを視覚保持し操作とsemanticsから除外する', (
    tester,
  ) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TimerScreen(activity: activity, saveRunningSession: (_) async {}),
      ),
    );

    expect(timerPhase('ready'), findsOneWidget);
    expect(timerPhase('runningCountdown'), findsNothing);

    await tester.tap(find.text('はじめる'));
    await tester.pump();

    final outgoingReady = timerPhase('ready');
    final incomingRunning = timerPhase('runningCountdown');
    expect(outgoingReady, findsOneWidget);
    expect(incomingRunning, findsOneWidget);
    expect(
      find.ancestor(of: outgoingReady, matching: find.byType(FadeTransition)),
      findsWidgets,
    );
    expect(
      tester
          .widgetList<IgnorePointer>(
            find.ancestor(
              of: outgoingReady,
              matching: find.byType(IgnorePointer),
            ),
          )
          .any((widget) => widget.ignoring),
      isTrue,
    );
    expect(
      tester
          .widgetList<ExcludeSemantics>(
            find.ancestor(
              of: outgoingReady,
              matching: find.byType(ExcludeSemantics),
            ),
          )
          .any((widget) => widget.excluding),
      isTrue,
    );
    expect(
      find.ancestor(
        of: incomingRunning,
        matching: find.byType(ExcludeSemantics),
      ),
      findsNothing,
    );
    expect(find.text('1分だけ。'), findsOneWidget);
    expect(find.text('終了'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    expect(timerPhase('ready'), findsNothing);
    expect(timerPhase('runningCountdown'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('はじめるは保存成功後すぐrunning phaseへ入り開始時刻を遅延しない', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    Session? savedSession;

    await tester.pumpWidget(
      MaterialApp(
        home: TimerScreen(
          activity: activity,
          saveRunningSession: (session) async {
            savedSession = session;
          },
        ),
      ),
    );

    expect(timerPhaseKey(tester), const ValueKey<String>('timer-phase-ready'));
    await tester.tap(find.text('はじめる'));
    await tester.pump();

    expect(savedSession, isNotNull);
    expect(savedSession?.startedAt, isNotNull);
    expect(
      timerPhaseKey(tester),
      const ValueKey<String>('timer-phase-runningCountdown'),
    );
    expect(find.text('終了'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('running countdownのtickではphase keyを変えない', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final session = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: DateTime.now().subtract(const Duration(seconds: 10)),
      endedAt: null,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TimerScreen(activity: activity, initialSession: session),
      ),
    );

    final phaseKey = timerPhaseKey(tester);
    expect(phaseKey, const ValueKey<String>('timer-phase-runningCountdown'));

    await tester.pump(const Duration(milliseconds: 300));
    expect(timerPhaseKey(tester), phaseKey);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('59秒から60秒でrunning exceeded phaseへ切り替わる', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final session = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: DateTime.now().subtract(const Duration(seconds: 59)),
      endedAt: null,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TimerScreen(activity: activity, initialSession: session),
      ),
    );

    expect(
      timerPhaseKey(tester),
      const ValueKey<String>('timer-phase-runningCountdown'),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 1200));
    });
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      timerPhaseKey(tester),
      const ValueKey<String>('timer-phase-runningExceeded'),
    );
    expect(find.text('今日の1分、達成。'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('running exceededのtickではphase keyを変えない', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final session = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: DateTime.now().subtract(const Duration(seconds: 61)),
      endedAt: null,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TimerScreen(activity: activity, initialSession: session),
      ),
    );

    final phaseKey = timerPhaseKey(tester);
    expect(phaseKey, const ValueKey<String>('timer-phase-runningExceeded'));

    await tester.pump(const Duration(milliseconds: 300));
    expect(timerPhaseKey(tester), phaseKey);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('終了成功後は保存順序を維持してresult phaseへ切り替わる', (tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final session = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: DateTime.now().subtract(const Duration(seconds: 10)),
      endedAt: null,
    );
    final operations = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: TimerScreen(
          activity: activity,
          initialSession: session,
          saveSessionHistory: (_) async {
            operations.add('save');
          },
          clearRunningSession: () async {
            operations.add('clear');
          },
        ),
      ),
    );

    await tester.tap(find.text('終了'));
    await tester.pump();

    expect(operations, ['save', 'clear']);
    expect(timerPhaseKey(tester), const ValueKey<String>('timer-phase-result'));
    expect(find.text('始められた。それで十分。'), findsOneWidget);

    await tester.tap(find.text('おわる'));
    await tester.pump();
    expect(timerPhaseKey(tester), const ValueKey<String>('timer-phase-ready'));
  });

  testWidgets('実行中Sessionを保存してからタイマーを開始する', (WidgetTester tester) async {
    final now = DateTime.now();
    final activity = Activity(
      id: 'temporary-activity',
      name: '筋トレ',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    Session? savedSession;

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        monthlyExceededDuration: const Duration(minutes: 5),
        summaryMonth: now,
        saveRunningSession: (session) async {
          savedSession = session;
        },
        clearRunningSession: () async {},
        saveSessionHistory: (session) async {},
      ),
    );
    await tester.tap(find.text('はじめる'));
    await tester.pump();

    expect(savedSession?.activityId, activity.id);
    expect(savedSession?.endedAt, isNull);
    expect(savedSession?.startedAt, isNotNull);
    expect(savedSession?.id, isNot('current-session'));
    expect(savedSession?.id, startsWith('session-'));
    expect(
      savedSession?.id,
      'session-${savedSession?.startedAt.microsecondsSinceEpoch}',
    );
    expect(find.text('終了'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('活動を変更'), findsNothing);
    expect(find.text('通知を設定'), findsNothing);
    expect(find.text('このアプリについて'), findsNothing);
    expect(menuButton(), findsNothing);
    expect(find.textContaining('「1分だけ」のつもりで、今月'), findsNothing);

    await tester.tap(find.text('終了'));
    await tester.pump();
    expect(find.textContaining('「1分だけ」のつもりで、今月'), findsNothing);
  });

  testWidgets('はじめるの高速連打でもrunning Session保存は1回だけ', (tester) async {
    final saveCompleter = Completer<void>();
    var saveCalls = 0;
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        saveRunningSession: (_) {
          saveCalls++;
          return saveCompleter.future;
        },
      ),
    );
    await tester.tap(find.text('はじめる'));
    await tester.tap(find.text('はじめる'));
    await tester.pump();

    expect(saveCalls, 1);
    saveCompleter.complete();
    await tester.pump();
    expect(find.text('終了'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('実行中Sessionの保存失敗時はタイマーを開始しない', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '筋トレ',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        saveRunningSession: (session) async {
          throw Exception('save failed');
        },
      ),
    );
    await tester.tap(find.text('はじめる'));
    await tester.pump();

    expect(find.text('タイマーを開始できませんでした。もう一度お試しください。'), findsOneWidget);
    expect(find.text('はじめる'), findsOneWidget);
    expect(find.text('終了'), findsNothing);
  });

  testWidgets('60秒以上前の実行中Sessionを達成状態で復元する', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '筋トレ',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final runningSession = Session(
      id: 'current-session',
      activityId: activity.id,
      startedAt: DateTime.now().subtract(const Duration(minutes: 2)),
      endedAt: null,
    );

    await tester.pumpWidget(
      MyApp(activity: activity, runningSession: runningSession),
    );

    expect(find.text('今日の1分、達成。'), findsOneWidget);
    expect(find.text('はじめる'), findsNothing);
    expect(find.text('活動を変更'), findsNothing);
    expect(menuButton(), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Activity IDが異なる実行中Sessionは復元しない', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '筋トレ',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final runningSession = Session(
      id: 'current-session',
      activityId: 'different-activity',
      startedAt: DateTime.now().subtract(const Duration(minutes: 2)),
      endedAt: null,
    );

    await tester.pumpWidget(
      MyApp(activity: activity, runningSession: runningSession),
    );

    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('はじめる'), findsOneWidget);
    expect(menuButton(), findsOneWidget);
    expect(find.text('活動を変更'), findsNothing);
    expect(find.text('今日の1分、達成。'), findsNothing);
    expect(find.textContaining('「1分だけ」のつもりで、今月'), findsNothing);
  });

  testWidgets('終了時に実行中Sessionを削除して結果画面へ進む', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '筋トレ',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    Session? runningSession;
    Session? historySession;
    final operations = <String>[];

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        saveRunningSession: (session) async {
          runningSession = session;
        },
        saveSessionHistory: (session) async {
          operations.add('save');
          historySession = session;
        },
        clearRunningSession: () async {
          operations.add('clear');
        },
      ),
    );
    await tester.tap(find.text('はじめる'));
    await tester.pump();
    await tester.tap(find.text('終了'));
    await tester.pump();

    expect(operations, ['save', 'clear']);
    expect(historySession?.id, runningSession?.id);
    expect(historySession?.activityId, runningSession?.activityId);
    expect(historySession?.startedAt, runningSession?.startedAt);
    expect(historySession?.endedAt, isNotNull);
    expect(find.text('始められた。それで十分。'), findsOneWidget);
    expect(find.text('おわる'), findsOneWidget);
  });

  testWidgets('終了の高速連打でも履歴保存は1回だけ', (tester) async {
    final saveCompleter = Completer<void>();
    var historySaveCalls = 0;
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final runningSession = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: DateTime.now().subtract(const Duration(seconds: 10)),
      endedAt: null,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        runningSession: runningSession,
        saveSessionHistory: (_) {
          historySaveCalls++;
          return saveCompleter.future;
        },
        clearRunningSession: () async {},
      ),
    );
    await tester.tap(find.text('終了'));
    await tester.tap(find.text('終了'));
    await tester.pump();

    expect(historySaveCalls, 1);
    saveCompleter.complete();
    await tester.pump();
    expect(find.text('おわる'), findsOneWidget);
  });

  testWidgets('履歴保存失敗時は実行中Sessionを削除しない', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '筋トレ',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final now = DateTime.now();
    final runningSession = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: now.subtract(const Duration(minutes: 3)),
      endedAt: null,
    );
    var clearCallCount = 0;
    var historySaveAttempts = 0;
    Session? savedSession;

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        runningSession: runningSession,
        isComeback: true,
        runningSessionIsComeback: true,
        monthlyExceededDuration: const Duration(minutes: 5),
        summaryMonth: now,
        saveSessionHistory: (session) async {
          historySaveAttempts++;
          savedSession = session;
          if (historySaveAttempts == 1) {
            throw Exception('history save failed');
          }
        },
        clearRunningSession: () async {
          clearCallCount++;
        },
      ),
    );
    await tester.tap(find.text('終了'));
    await tester.pump();

    expect(clearCallCount, 0);
    expect(find.text('タイマーを終了できませんでした。もう一度お試しください。'), findsOneWidget);
    expect(find.text('終了'), findsOneWidget);
    expect(find.text('おわる'), findsNothing);
    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsNothing);

    await tester.tap(find.text('終了'));
    await tester.pump();
    await tester.tap(find.text('おわる'));
    await tester.pump();

    expect(historySaveAttempts, 2);
    expect(clearCallCount, 1);
    final monthlyTotal =
        const Duration(minutes: 5) +
        savedSession!.exceededDuration(savedSession!.endedAt!);
    expect(
      find.text(
        '「1分だけ」のつもりで、今月'
        '${formatMonthlyExceededDuration(monthlyTotal)}続けました。',
      ),
      findsOneWidget,
    );
  });

  testWidgets('実行中Sessionの削除失敗時は実行状態を維持する', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '筋トレ',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final now = DateTime.now();
    final runningSession = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: now.subtract(const Duration(minutes: 3)),
      endedAt: null,
    );
    var clearAttempts = 0;
    Session? savedSession;

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        runningSession: runningSession,
        isComeback: true,
        runningSessionIsComeback: true,
        monthlyExceededDuration: const Duration(minutes: 5),
        summaryMonth: now,
        saveSessionHistory: (session) async {
          savedSession = session;
        },
        clearRunningSession: () async {
          clearAttempts++;
          if (clearAttempts == 1) {
            throw Exception('clear failed');
          }
        },
      ),
    );
    await tester.tap(find.text('終了'));
    await tester.pump();

    expect(find.text('タイマーを終了できませんでした。もう一度お試しください。'), findsOneWidget);
    expect(find.text('終了'), findsOneWidget);
    expect(find.text('おわる'), findsNothing);
    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsNothing);

    await tester.tap(find.text('終了'));
    await tester.pump();
    await tester.tap(find.text('おわる'));
    await tester.pump();

    expect(clearAttempts, 2);
    final monthlyTotal =
        const Duration(minutes: 5) +
        savedSession!.exceededDuration(savedSession!.endedAt!);
    expect(
      find.text(
        '「1分だけ」のつもりで、今月'
        '${formatMonthlyExceededDuration(monthlyTotal)}続けました。',
      ),
      findsOneWidget,
    );
  });

  testWidgets('復元SessionのIDを維持して履歴へ保存する', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '筋トレ',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final runningSession = Session(
      id: 'restored-session-id',
      activityId: activity.id,
      startedAt: DateTime.now().subtract(const Duration(seconds: 10)),
      endedAt: null,
    );
    Session? historySession;

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        runningSession: runningSession,
        saveSessionHistory: (session) async {
          historySession = session;
        },
        clearRunningSession: () async {},
      ),
    );
    await tester.tap(find.text('終了'));
    await tester.pump();

    expect(historySession?.id, runningSession.id);
    expect(historySession?.startedAt, runningSession.startedAt);
    expect(historySession?.endedAt, isNotNull);
    expect(find.text('おわる'), findsOneWidget);
  });

  testWidgets('復帰と今日達成済みの文言を自然に併記する', (WidgetTester tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        completedOneMinuteDates: {today},
        comebackDates: {today},
        isComeback: true,
      ),
    );

    expect(find.text('おかえり。'), findsOneWidget);
    expect(find.text('今日の1分は、もうできてる。'), findsOneWidget);
    expect(find.text('もう1分だけ。'), findsOneWidget);
    expect(find.text('1分だけ。'), findsNothing);
    expect(find.text('はじめる'), findsOneWidget);
    expect(find.text('この7日'), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.stampKey), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsOneWidget);
  });

  testWidgets('今日が未達成なら既存の開始前文言を表示する', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        completedOneMinuteDates: {DateTime(2000, 1, 1)},
      ),
    );

    expect(find.text('今日の1分は、もうできてる。'), findsNothing);
    expect(find.text('おかえり。'), findsNothing);
    expect(find.text('1分だけ。'), findsOneWidget);
    expect(find.text('もう1分だけ。'), findsNothing);
    expect(find.text('この7日'), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.stampKey), findsNothing);
  });

  testWidgets('通常の達成日は既存のチェックスタンプを表示する', (WidgetTester tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(activity: activity, completedOneMinuteDates: {today}),
    );

    expect(find.byKey(RecentCompletionStamps.normalStampKey), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsNothing);
  });

  testWidgets('復帰時は開始前画面にだけおかえりを表示する', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        isComeback: true,
        saveRunningSession: (session) async {},
      ),
    );

    expect(find.text('おかえり。'), findsOneWidget);
    expect(find.text('1分だけ。'), findsOneWidget);
    expect(find.text('この7日'), findsOneWidget);

    await tester.tap(find.text('はじめる'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('おかえり。'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('1分達成Sessionの終了後は再起動なしで達成済み表示になる', (WidgetTester tester) async {
    final now = DateTime.now();
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final runningSession = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: now.subtract(const Duration(minutes: 3)),
      endedAt: null,
    );
    Session? savedSession;

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        runningSession: runningSession,
        isComeback: true,
        runningSessionIsComeback: true,
        monthlyExceededDuration: const Duration(minutes: 5),
        summaryMonth: now,
        saveSessionHistory: (session) async {
          savedSession = session;
        },
        clearRunningSession: () async {},
      ),
    );
    await tester.tap(find.text('終了'));
    await tester.pump();
    await tester.tap(find.text('おわる'));
    await tester.pump();

    expect(find.text('今日の1分は、もうできてる。'), findsOneWidget);
    expect(find.text('もう1分だけ。'), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.stampKey), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.normalStampKey), findsNothing);
    final monthlyTotal =
        const Duration(minutes: 5) +
        savedSession!.exceededDuration(savedSession!.endedAt!);
    expect(
      find.text(
        '「1分だけ」のつもりで、今月'
        '${formatMonthlyExceededDuration(monthlyTotal)}続けました。',
      ),
      findsOneWidget,
    );
  });

  testWidgets('1分未満Sessionの終了後は達成済み表示にしない', (WidgetTester tester) async {
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final now = DateTime.now();
    final runningSession = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: now.subtract(const Duration(seconds: 10)),
      endedAt: null,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        runningSession: runningSession,
        isComeback: true,
        runningSessionIsComeback: true,
        monthlyExceededDuration: const Duration(minutes: 5),
        summaryMonth: now,
        saveSessionHistory: (session) async {},
        clearRunningSession: () async {},
      ),
    );
    await tester.tap(find.text('終了'));
    await tester.pump();
    await tester.tap(find.text('おわる'));
    await tester.pump();

    expect(find.text('今日の1分は、もうできてる。'), findsNothing);
    expect(find.text('1分だけ。'), findsOneWidget);
    expect(find.byKey(RecentCompletionStamps.stampKey), findsNothing);
    expect(find.byKey(RecentCompletionStamps.comebackStampKey), findsNothing);
    expect(find.text('「1分だけ」のつもりで、今月5分続けました。'), findsOneWidget);
  });

  testWidgets('表示対象月とrecordDateの月が異なるSessionは即時加算しない', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final previousMonthDate = DateTime(now.year, now.month, 0, 23, 59);
    final activity = Activity(
      id: 'temporary-activity',
      name: '読書',
      createdAt: DateTime(2026, 7, 7),
      updatedAt: DateTime(2026, 7, 7),
      isActive: true,
    );
    final runningSession = Session(
      id: 'running-session',
      activityId: activity.id,
      startedAt: previousMonthDate,
      endedAt: null,
    );

    await tester.pumpWidget(
      MyApp(
        activity: activity,
        runningSession: runningSession,
        monthlyExceededDuration: const Duration(minutes: 5),
        summaryMonth: now,
        saveSessionHistory: (session) async {},
        clearRunningSession: () async {},
      ),
    );
    await tester.tap(find.text('終了'));
    await tester.pump();
    await tester.tap(find.text('おわる'));
    await tester.pump();

    expect(find.text('「1分だけ」のつもりで、今月5分続けました。'), findsOneWidget);
  });
}
