import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/models/notification_settings.dart';
import 'package:one_minute/services/notification_service.dart';

void main() {
  const enabled = NotificationSettings(enabled: true, hour: 21, minute: 30);

  test('Android通知用drawableが期待resource名で存在する', () {
    final icon = File(
      'android/app/src/main/res/drawable/'
      '${NotificationService.androidNotificationIcon}.xml',
    );

    expect(icon.existsSync(), isTrue);
  });

  test('固定IDと固定本文で1日1回の予約要求を作る', () async {
    final cancelledIds = <int>[];
    DailyNotificationRequest? request;
    final service = NotificationService(
      cancelCallback: (id) async {
        cancelledIds.add(id);
      },
      scheduleCallback: (value) async {
        request = value;
      },
    );

    await service.scheduleDaily(enabled);

    expect(cancelledIds, [NotificationService.notificationId]);
    expect(request?.id, NotificationService.notificationId);
    expect(request?.body, '1分後には、やめていい。');
    expect(request?.androidIcon, NotificationService.androidNotificationIcon);
    expect(NotificationService.androidNotificationIcon, 'ic_notification');
    expect(
      NotificationService.androidInitializationSettings.defaultIcon,
      'ic_notification',
    );
    expect(
      NotificationService.androidNotificationDetails.icon,
      'ic_notification',
    );
    expect(request?.hour, 21);
    expect(request?.minute, 30);
  });

  test('同じ固定IDを取消してから予約を更新する', () async {
    final operations = <String>[];
    final service = NotificationService(
      cancelCallback: (id) async {
        operations.add('cancel:$id');
      },
      scheduleCallback: (request) async {
        operations.add('schedule:${request.id}:${request.hour}');
      },
    );

    await service.scheduleDaily(enabled);
    await service.scheduleDaily(
      const NotificationSettings(enabled: true, hour: 22, minute: 0),
    );

    expect(operations, [
      'cancel:1',
      'schedule:1:21',
      'cancel:1',
      'schedule:1:22',
    ]);
  });

  test('cancelは固定通知IDだけを取り消す', () async {
    int? cancelledId;
    final service = NotificationService(
      cancelCallback: (id) async {
        cancelledId = id;
      },
    );

    await service.cancelDaily();

    expect(cancelledId, NotificationService.notificationId);
  });

  test('保存済みOFFの再同期ではpermissionもscheduleも呼ばない', () async {
    var permissionCalls = 0;
    var scheduleCalls = 0;
    final service = NotificationService(
      requestPermissionCallback: () async {
        permissionCalls++;
        return true;
      },
      scheduleCallback: (_) async {
        scheduleCalls++;
      },
    );

    final succeeded = await service.resync(NotificationSettings.defaults);

    expect(succeeded, isTrue);
    expect(permissionCalls, 0);
    expect(scheduleCalls, 0);
  });

  test('保存済みONはpermissionを要求せず再同期する', () async {
    var permissionCalls = 0;
    var scheduleCalls = 0;
    final service = NotificationService(
      requestPermissionCallback: () async {
        permissionCalls++;
        return true;
      },
      cancelCallback: (_) async {},
      scheduleCallback: (_) async {
        scheduleCalls++;
      },
    );

    final succeeded = await service.resync(enabled);

    expect(succeeded, isTrue);
    expect(permissionCalls, 0);
    expect(scheduleCalls, 1);
  });

  test('起動時の再同期失敗を成功として返さない', () async {
    final service = NotificationService(
      cancelCallback: (_) async {},
      scheduleCallback: (_) async {
        throw Exception('schedule failed');
      },
    );

    expect(await service.resync(enabled), isFalse);
  });
}
