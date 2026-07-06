import 'package:one_minute/models/activity.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ActivityStorage {
  ActivityStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _idKey = 'activity.id';
  static const _nameKey = 'activity.name';
  static const _createdAtKey = 'activity.createdAt';
  static const _updatedAtKey = 'activity.updatedAt';
  static const _isActiveKey = 'activity.isActive';

  final SharedPreferencesAsync _preferences;

  Future<void> saveActivity(Activity activity) async {
    await _preferences.setString(_idKey, activity.id);
    await _preferences.setString(_nameKey, activity.name);
    await _preferences.setString(
      _createdAtKey,
      activity.createdAt.toIso8601String(),
    );
    await _preferences.setString(
      _updatedAtKey,
      activity.updatedAt.toIso8601String(),
    );
    await _preferences.setBool(_isActiveKey, activity.isActive);
  }

  Future<Activity?> loadActivity() async {
    try {
      final id = await _preferences.getString(_idKey);
      final name = await _preferences.getString(_nameKey);
      final createdAtValue = await _preferences.getString(_createdAtKey);
      final updatedAtValue = await _preferences.getString(_updatedAtKey);
      final isActive = await _preferences.getBool(_isActiveKey);

      if (id == null ||
          name == null ||
          name.trim().isEmpty ||
          createdAtValue == null ||
          updatedAtValue == null ||
          isActive == null) {
        return null;
      }

      final createdAt = DateTime.tryParse(createdAtValue);
      final updatedAt = DateTime.tryParse(updatedAtValue);
      if (createdAt == null || updatedAt == null) {
        return null;
      }

      return Activity(
        id: id,
        name: name,
        createdAt: createdAt,
        updatedAt: updatedAt,
        isActive: isActive,
      );
    } on Object {
      return null;
    }
  }
}
