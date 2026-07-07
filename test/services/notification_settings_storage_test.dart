import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/models/notification_settings.dart';
import 'package:one_minute/services/notification_settings_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  group('NotificationSettingsStorage', () {
    late SharedPreferencesAsync preferences;

    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      preferences = SharedPreferencesAsync();
    });

    test('未保存ならOFFかつ21:00を返す', () async {
      final storage = NotificationSettingsStorage(preferences: preferences);

      final settings = await storage.loadSettings();

      expect(settings.enabled, isFalse);
      expect(settings.hour, 21);
      expect(settings.minute, 0);
    });

    test('enabled、hour、minuteを1件の値として保存・復元する', () async {
      final storage = NotificationSettingsStorage(preferences: preferences);

      await storage.saveSettings(
        const NotificationSettings(enabled: true, hour: 6, minute: 45),
      );
      final settings = await storage.loadSettings();

      expect(settings.enabled, isTrue);
      expect(settings.hour, 6);
      expect(settings.minute, 45);
    });

    test('hourが不正なら安全なデフォルトへ戻す', () async {
      await preferences.setString(
        NotificationSettingsStorage.settingsKey,
        jsonEncode({'enabled': true, 'hour': 24, 'minute': 0}),
      );
      final storage = NotificationSettingsStorage(preferences: preferences);

      final settings = await storage.loadSettings();

      expect(settings.enabled, isFalse);
      expect(settings.hour, 21);
      expect(settings.minute, 0);
    });

    test('minuteが不正なら安全なデフォルトへ戻す', () async {
      await preferences.setString(
        NotificationSettingsStorage.settingsKey,
        jsonEncode({'enabled': true, 'hour': 21, 'minute': -1}),
      );
      final storage = NotificationSettingsStorage(preferences: preferences);

      final settings = await storage.loadSettings();

      expect(settings.enabled, isFalse);
      expect(settings.hour, 21);
      expect(settings.minute, 0);
    });

    test('不完全な保存値から勝手にONへしない', () async {
      await preferences.setString(
        NotificationSettingsStorage.settingsKey,
        jsonEncode({'enabled': true, 'hour': 21}),
      );
      final storage = NotificationSettingsStorage(preferences: preferences);

      final settings = await storage.loadSettings();

      expect(settings.enabled, isFalse);
      expect(settings.hour, 21);
      expect(settings.minute, 0);
    });

    test('不正時刻は保存しない', () async {
      final storage = NotificationSettingsStorage(preferences: preferences);

      await expectLater(
        storage.saveSettings(
          const NotificationSettings(enabled: true, hour: 21, minute: 60),
        ),
        throwsArgumentError,
      );
      expect(
        await preferences.getString(NotificationSettingsStorage.settingsKey),
        isNull,
      );
    });
  });
}
