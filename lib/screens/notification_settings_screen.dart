import 'package:flutter/material.dart';
import 'package:one_minute/models/notification_settings.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({
    super.key,
    required this.initialSettings,
    required this.requestPermission,
    required this.scheduleDaily,
    required this.cancelDaily,
    required this.saveSettings,
    required this.onSettingsChanged,
    this.initialSyncFailed = false,
    this.selectTime,
  });

  final NotificationSettings initialSettings;
  final Future<bool> Function() requestPermission;
  final Future<void> Function(NotificationSettings settings) scheduleDaily;
  final Future<void> Function() cancelDaily;
  final Future<void> Function(NotificationSettings settings) saveSettings;
  final ValueChanged<NotificationSettings> onSettingsChanged;
  final bool initialSyncFailed;
  final Future<TimeOfDay?> Function(
    BuildContext context,
    TimeOfDay initialTime,
  )?
  selectTime;

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  static const _permissionError = '通知を有効にできませんでした。端末の通知設定をご確認ください。';
  static const _operationError = '通知設定を変更できませんでした。もう一度お試しください。';

  late NotificationSettings _settings;
  bool _isUpdating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
    if (widget.initialSyncFailed) {
      _error = _operationError;
    }
  }

  Future<void> _toggle(bool enabled) async {
    if (_isUpdating || enabled == _settings.enabled) {
      return;
    }

    setState(() {
      _isUpdating = true;
      _error = null;
    });

    if (enabled) {
      await _enable();
    } else {
      await _disable();
    }
  }

  Future<void> _enable() async {
    try {
      final permitted = await widget.requestPermission();
      if (!permitted) {
        _finishWithError(_permissionError);
        return;
      }

      final next = NotificationSettings(
        enabled: true,
        hour: _settings.hour,
        minute: _settings.minute,
      );
      await widget.scheduleDaily(next);
      try {
        await widget.saveSettings(next);
      } on Object {
        await _tryCancel();
        rethrow;
      }
      _finishSuccessfully(next);
    } on Object {
      _finishWithError(_operationError);
    }
  }

  Future<void> _disable() async {
    final previous = _settings;
    try {
      await widget.cancelDaily();
      final next = NotificationSettings(
        enabled: false,
        hour: previous.hour,
        minute: previous.minute,
      );
      try {
        await widget.saveSettings(next);
      } on Object {
        await _trySchedule(previous);
        rethrow;
      }
      _finishSuccessfully(next);
    } on Object {
      _finishWithError(_operationError);
    }
  }

  Future<void> _selectTime() async {
    if (!_settings.enabled || _isUpdating) {
      return;
    }

    final initialTime = TimeOfDay(
      hour: _settings.hour,
      minute: _settings.minute,
    );
    final selectTime = widget.selectTime;
    final selected = selectTime == null
        ? await showTimePicker(context: context, initialTime: initialTime)
        : await selectTime(context, initialTime);
    if (selected == null || !mounted) {
      return;
    }
    if (selected.hour == _settings.hour &&
        selected.minute == _settings.minute) {
      return;
    }

    final previous = _settings;
    final next = NotificationSettings(
      enabled: true,
      hour: selected.hour,
      minute: selected.minute,
    );
    setState(() {
      _isUpdating = true;
      _error = null;
    });

    try {
      await widget.scheduleDaily(next);
      await widget.saveSettings(next);
      _finishSuccessfully(next);
    } on Object {
      await _trySchedule(previous);
      _finishWithError(_operationError);
    }
  }

  Future<void> _tryCancel() async {
    try {
      await widget.cancelDaily();
    } on Object {
      // The original OFF state remains visible; the error is shown below.
    }
  }

  Future<void> _trySchedule(NotificationSettings settings) async {
    try {
      await widget.scheduleDaily(settings);
    } on Object {
      // Best-effort rollback. The original setting remains visible on failure.
    }
  }

  void _finishSuccessfully(NotificationSettings settings) {
    if (!mounted) {
      return;
    }
    setState(() {
      _settings = settings;
      _isUpdating = false;
      _error = null;
    });
    widget.onSettingsChanged(settings);
  }

  void _finishWithError(String error) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isUpdating = false;
      _error = error;
    });
  }

  String _formatTime(NotificationSettings settings) {
    final hour = settings.hour.toString().padLeft(2, '0');
    final minute = settings.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isUpdating,
      child: Scaffold(
        appBar: AppBar(title: const Text('通知')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: const Text('通知を受け取る'),
                    value: _settings.enabled,
                    onChanged: _isUpdating ? null : _toggle,
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    key: const Key('notification-time-button'),
                    onPressed: _settings.enabled && !_isUpdating
                        ? _selectTime
                        : null,
                    child: Text(_formatTime(_settings)),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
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
      ),
    );
  }
}
