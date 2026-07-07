import 'dart:convert';

import 'package:one_minute/models/notification_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsStorage {
  NotificationSettingsStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const settingsKey = 'notification.settings';

  final SharedPreferencesAsync _preferences;

  Future<NotificationSettings> loadSettings() async {
    try {
      final value = await _preferences.getString(settingsKey);
      if (value == null) {
        return NotificationSettings.defaults;
      }

      final decoded = jsonDecode(value);
      if (decoded is! Map<String, dynamic>) {
        return NotificationSettings.defaults;
      }

      final enabled = decoded['enabled'];
      final hour = decoded['hour'];
      final minute = decoded['minute'];
      if (enabled is! bool || hour is! int || minute is! int) {
        return NotificationSettings.defaults;
      }

      final settings = NotificationSettings(
        enabled: enabled,
        hour: hour,
        minute: minute,
      );
      return settings.hasValidTime ? settings : NotificationSettings.defaults;
    } on Object {
      return NotificationSettings.defaults;
    }
  }

  Future<void> saveSettings(NotificationSettings settings) async {
    if (!settings.hasValidTime) {
      throw ArgumentError('通知時刻が有効範囲外です。');
    }

    final value = jsonEncode({
      'enabled': settings.enabled,
      'hour': settings.hour,
      'minute': settings.minute,
    });
    await _preferences.setString(settingsKey, value);
  }
}
