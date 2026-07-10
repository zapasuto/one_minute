import 'dart:async';

import 'package:flutter/material.dart';
import 'package:one_minute/models/activity.dart';
import 'package:one_minute/models/notification_settings.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/screens/menu_screen.dart';
import 'package:one_minute/services/running_session_storage.dart';
import 'package:one_minute/services/session_history_storage.dart';
import 'package:one_minute/utils/duration_formatter.dart';
import 'package:one_minute/widgets/recent_completion_stamps.dart';

enum _TimerViewPhase { ready, runningCountdown, runningExceeded, result }

class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    required this.activity,
    this.initialSession,
    this.saveActivity,
    this.saveRunningSession,
    this.clearRunningSession,
    this.saveSessionHistory,
    this.completedOneMinuteDates = const {},
    this.comebackDates = const {},
    this.sessionHistory = const [],
    this.isComeback = false,
    this.initialSessionIsComeback = false,
    this.monthlyExceededDuration = Duration.zero,
    this.summaryMonth,
    this.notificationSettings = NotificationSettings.defaults,
    this.notificationSyncFailed = false,
    this.requestNotificationPermission,
    this.scheduleDailyNotification,
    this.cancelDailyNotification,
    this.saveNotificationSettings,
  });

  final Activity activity;
  final Session? initialSession;
  final Future<void> Function(Activity activity)? saveActivity;
  final Future<void> Function(Session session)? saveRunningSession;
  final Future<void> Function()? clearRunningSession;
  final Future<void> Function(Session session)? saveSessionHistory;
  final Set<DateTime> completedOneMinuteDates;
  final Set<DateTime> comebackDates;
  final List<Session> sessionHistory;
  final bool isComeback;
  final bool initialSessionIsComeback;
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
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  static const _oneMinute = Duration(minutes: 1);
  static const _phaseSwitcherKey = Key('timer-phase-switcher');
  static const _phaseFadeDuration = Duration(milliseconds: 180);

  final _sessionHistoryStorage = SessionHistoryStorage();
  late Activity _activity;
  Session? _session;
  late final Set<DateTime> _completedOneMinuteDates;
  late final Set<DateTime> _comebackDates;
  late final List<Session> _sessionHistory;
  bool _currentSessionIsComeback = false;
  late Duration _monthlyExceededDuration;
  late final DateTime _summaryMonth;
  late NotificationSettings _notificationSettings;
  bool _notificationSyncFailed = false;
  Timer? _refreshTimer;
  bool _isStarting = false;
  bool _isFinishing = false;
  bool _isNavigating = false;
  String? _startError;
  String? _finishError;

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    _session = widget.initialSession;
    _completedOneMinuteDates = Set<DateTime>.of(widget.completedOneMinuteDates);
    _comebackDates = Set<DateTime>.of(widget.comebackDates);
    _sessionHistory = List<Session>.of(widget.sessionHistory);
    _currentSessionIsComeback = _session == null
        ? false
        : widget.initialSessionIsComeback;
    _monthlyExceededDuration = widget.monthlyExceededDuration;
    final summaryMonth = widget.summaryMonth ?? DateTime.now();
    _summaryMonth = DateTime(summaryMonth.year, summaryMonth.month);
    _notificationSettings = widget.notificationSettings;
    _notificationSyncFailed = widget.notificationSyncFailed;
    if (_session != null) {
      _startRefreshTimer();
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _start() async {
    if (_isStarting) {
      return;
    }

    final now = DateTime.now();
    final session = Session(
      id: 'session-${now.microsecondsSinceEpoch}',
      activityId: _activity.id,
      startedAt: now,
      endedAt: null,
    );

    setState(() {
      _isStarting = true;
      _startError = null;
    });

    try {
      final saveRunningSession =
          widget.saveRunningSession ??
          RunningSessionStorage().saveRunningSession;
      await saveRunningSession(session);

      if (!mounted) {
        return;
      }

      setState(() {
        _session = session;
        _currentSessionIsComeback = widget.isComeback;
        _isStarting = false;
      });
      _startRefreshTimer();
    } on Object {
      if (!mounted) {
        return;
      }

      setState(() {
        _isStarting = false;
        _startError = 'タイマーを開始できませんでした。もう一度お試しください。';
      });
    }
  }

  Future<void> _finish() async {
    final session = _session;
    if (session == null || session.endedAt != null || _isFinishing) {
      return;
    }

    final endedAt = DateTime.now();
    final endedSession = Session(
      id: session.id,
      activityId: session.activityId,
      startedAt: session.startedAt,
      endedAt: endedAt,
    );
    _refreshTimer?.cancel();
    _refreshTimer = null;

    setState(() {
      _isFinishing = true;
      _finishError = null;
    });

    try {
      final saveSessionHistory =
          widget.saveSessionHistory ?? _sessionHistoryStorage.saveSession;
      await saveSessionHistory(endedSession);

      final clearRunningSession =
          widget.clearRunningSession ??
          RunningSessionStorage().clearRunningSession;
      await clearRunningSession();

      if (!mounted) {
        return;
      }

      setState(() {
        if (endedSession.hasCompletedOneMinute(endedAt)) {
          _completedOneMinuteDates.add(endedSession.recordDate);
          if (_currentSessionIsComeback) {
            _comebackDates.add(endedSession.recordDate);
          }
        }
        _sessionHistory.add(endedSession);
        final recordDate = endedSession.recordDate;
        if (recordDate.year == _summaryMonth.year &&
            recordDate.month == _summaryMonth.month) {
          _monthlyExceededDuration += endedSession.exceededDuration(endedAt);
        }
        _session = endedSession;
        _isFinishing = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }

      setState(() {
        _isFinishing = false;
        _finishError = 'タイマーを終了できませんでした。もう一度お試しください。';
      });
      _startRefreshTimer();
    }
  }

  void _reset() {
    _refreshTimer?.cancel();
    _refreshTimer = null;

    setState(() {
      _session = null;
      _currentSessionIsComeback = false;
      _startError = null;
      _finishError = null;
      _isStarting = false;
      _isFinishing = false;
    });
  }

  Future<void> _openMenu() async {
    if (_isNavigating) {
      return;
    }
    setState(() {
      _isNavigating = true;
    });

    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => MenuScreen(
            activity: _activity,
            sessionHistory: _sessionHistory,
            notificationSettings: _notificationSettings,
            notificationSyncFailed: _notificationSyncFailed,
            saveActivity: widget.saveActivity,
            requestNotificationPermission: widget.requestNotificationPermission,
            scheduleDailyNotification: widget.scheduleDailyNotification,
            cancelDailyNotification: widget.cancelDailyNotification,
            saveNotificationSettings: widget.saveNotificationSettings,
            onActivityChanged: (activity) {
              if (!mounted) {
                return;
              }
              setState(() {
                _activity = activity;
              });
            },
            onNotificationSettingsChanged: (settings) {
              if (!mounted) {
                return;
              }
              setState(() {
                _notificationSettings = settings;
                _notificationSyncFailed = false;
              });
            },
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isNavigating = false;
        });
      }
    }
  }

  String _formatTimer(Duration duration) {
    final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatResult(Duration duration) {
    final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;

    if (minutes == 0) {
      return '$seconds秒';
    }

    return '$minutes分${seconds.toString().padLeft(2, '0')}秒';
  }

  int _remainingSeconds(Duration elapsed) {
    final remainingMicroseconds =
        _oneMinute.inMicroseconds - elapsed.inMicroseconds;
    if (remainingMicroseconds <= 0) {
      return 0;
    }

    return (remainingMicroseconds + Duration.microsecondsPerSecond - 1) ~/
        Duration.microsecondsPerSecond;
  }

  _TimerViewPhase _viewPhase(Session? session, DateTime now) {
    if (session == null) {
      return _TimerViewPhase.ready;
    }

    if (session.endedAt != null) {
      return _TimerViewPhase.result;
    }

    return session.hasCompletedOneMinute(now)
        ? _TimerViewPhase.runningExceeded
        : _TimerViewPhase.runningCountdown;
  }

  Key _phaseKey(_TimerViewPhase phase) {
    return ValueKey<String>('timer-phase-${phase.name}');
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final now = DateTime.now();
    final phase = _viewPhase(session, now);
    final switchDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _phaseFadeDuration;

    return Scaffold(
      appBar: AppBar(
        title: const Text('1分だけ！'),
        actions: [
          if (session == null)
            IconButton(
              tooltip: 'メニュー',
              onPressed: _isNavigating ? null : _openMenu,
              icon: const Icon(Icons.more_horiz_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const pagePadding = 24.0;
            final minimumContentHeight = constraints.maxHeight > pagePadding * 2
                ? constraints.maxHeight - pagePadding * 2
                : 0.0;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(pagePadding),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minimumContentHeight),
                child: AnimatedSwitcher(
                  key: _phaseSwitcherKey,
                  duration: switchDuration,
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeOut,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  layoutBuilder: (currentChild, previousChildren) {
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        for (final child in previousChildren)
                          IgnorePointer(child: ExcludeSemantics(child: child)),
                        ?currentChild,
                      ],
                    );
                  },
                  child: Center(
                    key: _phaseKey(phase),
                    child: switch (phase) {
                      _TimerViewPhase.ready => _buildReady(now),
                      _TimerViewPhase.runningCountdown ||
                      _TimerViewPhase.runningExceeded => _buildRunning(
                        session!,
                        now,
                      ),
                      _TimerViewPhase.result => _buildResult(session!, now),
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildReady(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final completedToday = _completedOneMinuteDates.contains(today);

    return _content(
      children: [
        Text(_activity.name),
        if (widget.isComeback) ...[
          const SizedBox(height: 16),
          const Text('おかえり。'),
        ],
        if (completedToday) ...[
          SizedBox(height: widget.isComeback ? 8 : 16),
          const Text('今日の1分は、もうできてる。'),
        ],
        const SizedBox(height: 32),
        Text('1:00', style: Theme.of(context).textTheme.displayLarge),
        const SizedBox(height: 16),
        Text(completedToday ? 'もう1分だけ。' : '1分だけ。'),
        const SizedBox(height: 32),
        FilledButton(
          onPressed: _isStarting ? null : _start,
          child: const Text('はじめる'),
        ),
        if (_startError != null) ...[
          const SizedBox(height: 12),
          Text(
            _startError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 24),
        RecentCompletionStamps(
          completedOneMinuteDates: _completedOneMinuteDates,
          comebackDates: _comebackDates,
          today: today,
        ),
        if (_monthlyExceededDuration.inSeconds > 0) ...[
          const SizedBox(height: 24),
          Text(
            '「1分だけ」のつもりで、今月'
            '${formatMonthlyExceededDuration(_monthlyExceededDuration)}'
            '続けました。',
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildRunning(Session session, DateTime now) {
    final elapsed = session.elapsedDuration(now);

    if (session.hasCompletedOneMinute(now)) {
      return _content(
        children: [
          Text('✓', style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 16),
          const Text('今日の1分、達成。'),
          const SizedBox(height: 24),
          Text(
            '+${_formatTimer(session.exceededDuration(now))}',
            style: Theme.of(context).textTheme.displayLarge,
          ),
          const SizedBox(height: 32),
          _buildFinishControls(),
        ],
      );
    }

    final remainingSeconds = _remainingSeconds(elapsed);
    return _content(
      children: [
        Text(_activity.name),
        const SizedBox(height: 32),
        Text(
          _formatTimer(Duration(seconds: remainingSeconds)),
          style: Theme.of(context).textTheme.displayLarge,
        ),
        const SizedBox(height: 16),
        Text('あと$remainingSeconds秒。'),
        const SizedBox(height: 32),
        _buildFinishControls(),
      ],
    );
  }

  Widget _buildResult(Session session, DateTime now) {
    final elapsed = session.elapsedDuration(now);
    final completed = session.hasCompletedOneMinute(now);

    return _content(
      children: [
        Text(
          '今日は ${_formatResult(elapsed)}。',
          style: Theme.of(context).textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Text(completed ? '1分のつもりだったのにね。' : '始められた。それで十分。'),
        const SizedBox(height: 32),
        FilledButton(onPressed: _reset, child: const Text('おわる')),
      ],
    );
  }

  Widget _buildFinishControls() {
    return Column(
      children: [
        OutlinedButton(
          onPressed: _isFinishing ? null : _finish,
          child: const Text('終了'),
        ),
        if (_finishError != null) ...[
          const SizedBox(height: 12),
          Text(
            _finishError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _content({required List<Widget> children}) {
    return Column(mainAxisSize: MainAxisSize.min, children: children);
  }
}
