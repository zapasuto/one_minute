class NotificationSettings {
  const NotificationSettings({
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  static const defaults = NotificationSettings(
    enabled: false,
    hour: 21,
    minute: 0,
  );

  final bool enabled;
  final int hour;
  final int minute;

  bool get hasValidTime =>
      hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59;
}
