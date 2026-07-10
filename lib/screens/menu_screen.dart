import 'package:flutter/material.dart';
import 'package:one_minute/models/activity.dart';
import 'package:one_minute/models/notification_settings.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/screens/about_screen.dart';
import 'package:one_minute/screens/activity_edit_screen.dart';
import 'package:one_minute/screens/history_screen.dart';
import 'package:one_minute/screens/notification_settings_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({
    super.key,
    required this.activity,
    required this.sessionHistory,
    required this.notificationSettings,
    required this.notificationSyncFailed,
    required this.onActivityChanged,
    required this.onNotificationSettingsChanged,
    this.saveActivity,
    this.requestNotificationPermission,
    this.scheduleDailyNotification,
    this.cancelDailyNotification,
    this.saveNotificationSettings,
  });

  final Activity activity;
  final List<Session> sessionHistory;
  final NotificationSettings notificationSettings;
  final bool notificationSyncFailed;
  final ValueChanged<Activity> onActivityChanged;
  final ValueChanged<NotificationSettings> onNotificationSettingsChanged;
  final Future<void> Function(Activity activity)? saveActivity;
  final Future<bool> Function()? requestNotificationPermission;
  final Future<void> Function(NotificationSettings settings)?
  scheduleDailyNotification;
  final Future<void> Function()? cancelDailyNotification;
  final Future<void> Function(NotificationSettings settings)?
  saveNotificationSettings;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late Activity _activity;
  late NotificationSettings _notificationSettings;
  late bool _notificationSyncFailed;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    _notificationSettings = widget.notificationSettings;
    _notificationSyncFailed = widget.notificationSyncFailed;
  }

  Future<void> _pushHistory() {
    return _pushChild(
      MaterialPageRoute<void>(
        builder: (context) => HistoryScreen(
          sessions: widget.sessionHistory,
          today: DateTime.now(),
        ),
      ),
    );
  }

  Future<void> _pushActivityEdit() async {
    if (_isNavigating) {
      return;
    }

    setState(() {
      _isNavigating = true;
    });

    Activity? activity;
    try {
      activity = await Navigator.of(context).push<Activity>(
        MaterialPageRoute<Activity>(
          builder: (context) => ActivityEditScreen(
            initialActivity: _activity,
            saveActivity: widget.saveActivity,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          if (activity != null) {
            _activity = activity;
            widget.onActivityChanged(activity);
          }
          _isNavigating = false;
        });
      }
    }
  }

  Future<void> _pushNotificationSettings() {
    return _pushChild(
      MaterialPageRoute<void>(
        builder: (context) => NotificationSettingsScreen(
          initialSettings: _notificationSettings,
          initialSyncFailed: _notificationSyncFailed,
          requestPermission:
              widget.requestNotificationPermission ?? () async => false,
          scheduleDaily:
              widget.scheduleDailyNotification ??
              (_) async => throw StateError('通知Serviceが設定されていません。'),
          cancelDaily:
              widget.cancelDailyNotification ??
              () async => throw StateError('通知Serviceが設定されていません。'),
          saveSettings:
              widget.saveNotificationSettings ??
              (_) async => throw StateError('通知Storageが設定されていません。'),
          onSettingsChanged: (settings) {
            if (!mounted) {
              return;
            }
            setState(() {
              _notificationSettings = settings;
              _notificationSyncFailed = false;
            });
            widget.onNotificationSettingsChanged(settings);
          },
        ),
      ),
    );
  }

  Future<void> _pushAbout() {
    return _pushChild(
      MaterialPageRoute<void>(builder: (context) => const AboutScreen()),
    );
  }

  Future<void> _pushChild(Route<void> route) async {
    if (_isNavigating) {
      return;
    }

    setState(() {
      _isNavigating = true;
    });

    try {
      await Navigator.of(context).push(route);
    } finally {
      if (mounted) {
        setState(() {
          _isNavigating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('メニュー')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            _MenuTile(
              title: 'これまで',
              onTap: _isNavigating ? null : _pushHistory,
            ),
            _MenuTile(
              title: '活動',
              subtitle: _activity.name,
              onTap: _isNavigating ? null : _pushActivityEdit,
            ),
            _MenuTile(
              title: '通知',
              onTap: _isNavigating ? null : _pushNotificationSettings,
            ),
            _MenuTile(
              title: 'このアプリについて',
              onTap: _isNavigating ? null : _pushAbout,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.title, this.subtitle, required this.onTap});

  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
