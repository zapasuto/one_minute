import 'package:one_minute/models/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RunningSessionStorage {
  RunningSessionStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _idKey = 'runningSession.id';
  static const _activityIdKey = 'runningSession.activityId';
  static const _startedAtKey = 'runningSession.startedAt';

  final SharedPreferencesAsync _preferences;

  Future<void> saveRunningSession(Session session) async {
    if (session.endedAt != null) {
      throw ArgumentError('終了済みSessionは実行中として保存できません。');
    }

    await _preferences.setString(_idKey, session.id);
    await _preferences.setString(_activityIdKey, session.activityId);
    await _preferences.setString(
      _startedAtKey,
      session.startedAt.toIso8601String(),
    );
  }

  Future<Session?> loadRunningSession() async {
    try {
      final id = await _preferences.getString(_idKey);
      final activityId = await _preferences.getString(_activityIdKey);
      final startedAtValue = await _preferences.getString(_startedAtKey);

      if (id == null ||
          id.trim().isEmpty ||
          activityId == null ||
          activityId.trim().isEmpty ||
          startedAtValue == null) {
        return null;
      }

      final startedAt = DateTime.tryParse(startedAtValue);
      if (startedAt == null) {
        return null;
      }

      return Session(
        id: id,
        activityId: activityId,
        startedAt: startedAt,
        endedAt: null,
      );
    } on Object {
      return null;
    }
  }

  Future<void> clearRunningSession() async {
    await _preferences.remove(_idKey);
    await _preferences.remove(_activityIdKey);
    await _preferences.remove(_startedAtKey);
  }
}
