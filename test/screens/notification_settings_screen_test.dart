import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/models/notification_settings.dart';
import 'package:one_minute/screens/notification_settings_screen.dart';

void main() {
  Future<void> pumpScreen(
    WidgetTester tester, {
    NotificationSettings settings = NotificationSettings.defaults,
    Future<bool> Function()? requestPermission,
    Future<void> Function(NotificationSettings settings)? scheduleDaily,
    Future<void> Function()? cancelDaily,
    Future<void> Function(NotificationSettings settings)? saveSettings,
    ValueChanged<NotificationSettings>? onSettingsChanged,
    Future<TimeOfDay?> Function(BuildContext, TimeOfDay)? selectTime,
    bool initialSyncFailed = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: NotificationSettingsScreen(
          initialSettings: settings,
          requestPermission: requestPermission ?? () async => true,
          scheduleDaily: scheduleDaily ?? (_) async {},
          cancelDaily: cancelDaily ?? () async {},
          saveSettings: saveSettings ?? (_) async {},
          onSettingsChanged: onSettingsChanged ?? (_) {},
          selectTime: selectTime,
          initialSyncFailed: initialSyncFailed,
        ),
      ),
    );
  }

  testWidgets('デフォルトはOFFで21:00を表示し時刻変更できない', (tester) async {
    await pumpScreen(tester);

    expect(find.text('通知'), findsOneWidget);
    expect(find.text('通知を受け取る'), findsOneWidget);
    expect(find.text('21:00'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('notification-time-button')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('ON操作時にpermissionを要求し成功後だけscheduleと保存を行う', (tester) async {
    final operations = <String>[];
    NotificationSettings? saved;
    await pumpScreen(
      tester,
      requestPermission: () async {
        operations.add('permission');
        return true;
      },
      scheduleDaily: (settings) async {
        operations.add('schedule');
      },
      saveSettings: (settings) async {
        operations.add('save');
        saved = settings;
      },
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(operations, ['permission', 'schedule', 'save']);
    expect(saved?.enabled, isTrue);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('permission拒否ならOFFのまま静かなエラーを表示する', (tester) async {
    var scheduleCalls = 0;
    var saveCalls = 0;
    await pumpScreen(
      tester,
      requestPermission: () async => false,
      scheduleDaily: (_) async {
        scheduleCalls++;
      },
      saveSettings: (_) async {
        saveCalls++;
      },
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(scheduleCalls, 0);
    expect(saveCalls, 0);
    expect(find.text('通知を有効にできませんでした。端末の通知設定をご確認ください。'), findsOneWidget);
  });

  testWidgets('schedule失敗時はON設定を保存しない', (tester) async {
    var saveCalls = 0;
    await pumpScreen(
      tester,
      scheduleDaily: (_) async {
        throw Exception('schedule failed');
      },
      saveSettings: (_) async {
        saveCalls++;
      },
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(saveCalls, 0);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('ON保存失敗時は予約を取り消してOFF表示を維持する', (tester) async {
    final operations = <String>[];
    await pumpScreen(
      tester,
      scheduleDaily: (_) async {
        operations.add('schedule');
      },
      saveSettings: (_) async {
        operations.add('save');
        throw Exception('save failed');
      },
      cancelDaily: () async {
        operations.add('cancel');
      },
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(operations, ['schedule', 'save', 'cancel']);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('OFF成功時はcancel後にOFF設定を保存する', (tester) async {
    final operations = <String>[];
    NotificationSettings? saved;
    await pumpScreen(
      tester,
      settings: const NotificationSettings(enabled: true, hour: 21, minute: 0),
      cancelDaily: () async {
        operations.add('cancel');
      },
      saveSettings: (settings) async {
        operations.add('save');
        saved = settings;
      },
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(operations, ['cancel', 'save']);
    expect(saved?.enabled, isFalse);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('cancel失敗時はOFF設定を保存せずON表示を維持する', (tester) async {
    var saveCalls = 0;
    await pumpScreen(
      tester,
      settings: const NotificationSettings(enabled: true, hour: 21, minute: 0),
      cancelDaily: () async {
        throw Exception('cancel failed');
      },
      saveSettings: (_) async {
        saveCalls++;
      },
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(saveCalls, 0);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('OFF保存失敗時は元のON予約へ戻す', (tester) async {
    final operations = <String>[];
    await pumpScreen(
      tester,
      settings: const NotificationSettings(enabled: true, hour: 21, minute: 0),
      cancelDaily: () async {
        operations.add('cancel');
      },
      saveSettings: (_) async {
        operations.add('save');
        throw Exception('save failed');
      },
      scheduleDaily: (settings) async {
        operations.add('schedule:${settings.hour}');
      },
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(operations, ['cancel', 'save', 'schedule:21']);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('ON時刻変更で新時刻をscheduleして保存する', (tester) async {
    final scheduled = <NotificationSettings>[];
    NotificationSettings? saved;
    await pumpScreen(
      tester,
      settings: const NotificationSettings(enabled: true, hour: 21, minute: 0),
      selectTime: (_, _) async => const TimeOfDay(hour: 22, minute: 30),
      scheduleDaily: (settings) async {
        scheduled.add(settings);
      },
      saveSettings: (settings) async {
        saved = settings;
      },
    );

    await tester.tap(find.byKey(const Key('notification-time-button')));
    await tester.pump();

    expect(scheduled.single.hour, 22);
    expect(scheduled.single.minute, 30);
    expect(saved?.hour, 22);
    expect(find.text('22:30'), findsOneWidget);
  });

  testWidgets('時刻変更のschedule失敗時は保存せず元時刻を再予約する', (tester) async {
    final scheduledHours = <int>[];
    var saveCalls = 0;
    await pumpScreen(
      tester,
      settings: const NotificationSettings(enabled: true, hour: 21, minute: 0),
      selectTime: (_, _) async => const TimeOfDay(hour: 22, minute: 0),
      scheduleDaily: (settings) async {
        scheduledHours.add(settings.hour);
        if (settings.hour == 22) {
          throw Exception('schedule failed');
        }
      },
      saveSettings: (_) async {
        saveCalls++;
      },
    );

    await tester.tap(find.byKey(const Key('notification-time-button')));
    await tester.pump();

    expect(scheduledHours, [22, 21]);
    expect(saveCalls, 0);
    expect(find.text('21:00'), findsOneWidget);
  });

  testWidgets('時刻変更保存失敗時は元時刻を再予約して表示も戻す', (tester) async {
    final scheduledHours = <int>[];
    await pumpScreen(
      tester,
      settings: const NotificationSettings(enabled: true, hour: 21, minute: 0),
      selectTime: (_, _) async => const TimeOfDay(hour: 22, minute: 0),
      scheduleDaily: (settings) async {
        scheduledHours.add(settings.hour);
      },
      saveSettings: (_) async {
        throw Exception('save failed');
      },
    );

    await tester.tap(find.byKey(const Key('notification-time-button')));
    await tester.pump();

    expect(scheduledHours, [22, 21]);
    expect(find.text('21:00'), findsOneWidget);
  });

  testWidgets('起動時再同期失敗を設定画面内だけに表示する', (tester) async {
    await pumpScreen(tester, initialSyncFailed: true);

    expect(find.text('通知設定を変更できませんでした。もう一度お試しください。'), findsOneWidget);
  });
}
