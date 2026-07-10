import 'package:flutter/material.dart';
import 'package:one_minute/models/activity.dart';
import 'package:one_minute/models/notification_settings.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/screens/timer_screen.dart';
import 'package:one_minute/services/activity_storage.dart';

class ActivityEditScreen extends StatefulWidget {
  const ActivityEditScreen({
    super.key,
    this.initialActivity,
    this.saveActivity,
    this.saveRunningSession,
    this.clearRunningSession,
    this.saveSessionHistory,
    this.completedOneMinuteDates = const {},
    this.comebackDates = const {},
    this.sessionHistory = const [],
    this.isComeback = false,
    this.monthlyExceededDuration = Duration.zero,
    this.summaryMonth,
    this.notificationSettings = NotificationSettings.defaults,
    this.notificationSyncFailed = false,
    this.requestNotificationPermission,
    this.scheduleDailyNotification,
    this.cancelDailyNotification,
    this.saveNotificationSettings,
  });

  final Activity? initialActivity;
  final Future<void> Function(Activity activity)? saveActivity;
  final Future<void> Function(Session session)? saveRunningSession;
  final Future<void> Function()? clearRunningSession;
  final Future<void> Function(Session session)? saveSessionHistory;
  final Set<DateTime> completedOneMinuteDates;
  final Set<DateTime> comebackDates;
  final List<Session> sessionHistory;
  final bool isComeback;
  final Duration monthlyExceededDuration;
  final DateTime? summaryMonth;
  final NotificationSettings notificationSettings;
  final bool notificationSyncFailed;
  final Future<bool> Function()? requestNotificationPermission;
  final Future<void> Function(NotificationSettings settings)?
  scheduleDailyNotification;
  final Future<void> Function()? cancelDailyNotification;
  final Future<void> Function(NotificationSettings settings)?
  saveNotificationSettings;

  @override
  State<ActivityEditScreen> createState() => _ActivityEditScreenState();
}

class _ActivityEditScreenState extends State<ActivityEditScreen> {
  late final TextEditingController _nameController;
  String? _errorText;
  String? _saveError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialActivity?.name ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) {
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = '活動名を入力してください。';
        _saveError = null;
      });
      return;
    }

    final now = DateTime.now();
    final initialActivity = widget.initialActivity;
    final activity = initialActivity == null
        ? Activity(
            id: 'temporary-activity',
            name: name,
            createdAt: now,
            updatedAt: now,
            isActive: true,
          )
        : Activity(
            id: initialActivity.id,
            name: name,
            createdAt: initialActivity.createdAt,
            updatedAt: now,
            isActive: initialActivity.isActive,
          );

    setState(() {
      _errorText = null;
      _saveError = null;
      _isSaving = true;
    });

    try {
      final saveActivity =
          widget.saveActivity ?? ActivityStorage().saveActivity;
      await saveActivity(activity);

      if (!mounted) {
        return;
      }

      if (initialActivity != null) {
        Navigator.of(context).pop(activity);
        return;
      }

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) => TimerScreen(
            activity: activity,
            saveActivity: widget.saveActivity,
            saveRunningSession: widget.saveRunningSession,
            clearRunningSession: widget.clearRunningSession,
            saveSessionHistory: widget.saveSessionHistory,
            completedOneMinuteDates: widget.completedOneMinuteDates,
            comebackDates: widget.comebackDates,
            sessionHistory: widget.sessionHistory,
            isComeback: widget.isComeback,
            monthlyExceededDuration: widget.monthlyExceededDuration,
            summaryMonth: widget.summaryMonth,
            notificationSettings: widget.notificationSettings,
            notificationSyncFailed: widget.notificationSyncFailed,
            requestNotificationPermission: widget.requestNotificationPermission,
            scheduleDailyNotification: widget.scheduleDailyNotification,
            cancelDailyNotification: widget.cancelDailyNotification,
            saveNotificationSettings: widget.saveNotificationSettings,
          ),
        ),
      );
    } on Object {
      if (!mounted) {
        return;
      }

      setState(() {
        _isSaving = false;
        _saveError = '活動を保存できませんでした。もう一度お試しください。';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(title: const Text('1分だけ！')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'あなたの「1分」を決めよう。',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                const Text('何を1分だけする？'),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    errorText: _errorText,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: const Text('決定'),
                ),
                if (_saveError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _saveError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
