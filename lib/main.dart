import 'package:flutter/material.dart';
import 'package:one_minute/models/activity.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/screens/activity_edit_screen.dart';
import 'package:one_minute/screens/timer_screen.dart';
import 'package:one_minute/services/activity_storage.dart';
import 'package:one_minute/services/running_session_storage.dart';
import 'package:one_minute/services/session_history_storage.dart';
import 'package:one_minute/services/session_summary.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final activityStorage = ActivityStorage();
  final runningSessionStorage = RunningSessionStorage();
  final sessionHistoryStorage = SessionHistoryStorage();
  final activity = await activityStorage.loadActivity();
  final runningSession = await runningSessionStorage.loadRunningSession();
  final sessions = await sessionHistoryStorage.loadSessions();
  final now = DateTime.now();
  final completedOneMinuteDates = SessionSummary.completedOneMinuteDates(
    sessions,
  );
  final comebackDates = SessionSummary.comebackDates(sessions);
  final isComeback = SessionSummary.isComeback(sessions, now);
  final runningSessionIsComeback = runningSession == null
      ? false
      : SessionSummary.isComeback(sessions, runningSession.recordDate);
  final monthlyExceededDuration = SessionSummary.monthlyExceededDuration(
    sessions,
    now,
  );
  runApp(
    MyApp(
      activity: activity,
      runningSession: runningSession,
      completedOneMinuteDates: completedOneMinuteDates,
      comebackDates: comebackDates,
      isComeback: isComeback,
      runningSessionIsComeback: runningSessionIsComeback,
      monthlyExceededDuration: monthlyExceededDuration,
      summaryMonth: now,
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.activity,
    this.runningSession,
    this.completedOneMinuteDates = const {},
    this.comebackDates = const {},
    this.isComeback = false,
    this.runningSessionIsComeback = false,
    this.monthlyExceededDuration = Duration.zero,
    this.summaryMonth,
    this.saveActivity,
    this.saveRunningSession,
    this.clearRunningSession,
    this.saveSessionHistory,
  });

  final Activity? activity;
  final Session? runningSession;
  final Set<DateTime> completedOneMinuteDates;
  final Set<DateTime> comebackDates;
  final bool isComeback;
  final bool runningSessionIsComeback;
  final Duration monthlyExceededDuration;
  final DateTime? summaryMonth;
  final Future<void> Function(Activity activity)? saveActivity;
  final Future<void> Function(Session session)? saveRunningSession;
  final Future<void> Function()? clearRunningSession;
  final Future<void> Function(Session session)? saveSessionHistory;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '1分だけ！',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
      ),
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    final currentActivity = activity;
    if (currentActivity == null || !currentActivity.isActive) {
      return ActivityEditScreen(
        saveActivity: saveActivity,
        saveRunningSession: saveRunningSession,
        clearRunningSession: clearRunningSession,
        saveSessionHistory: saveSessionHistory,
        completedOneMinuteDates: completedOneMinuteDates,
        comebackDates: comebackDates,
        isComeback: isComeback,
        monthlyExceededDuration: monthlyExceededDuration,
        summaryMonth: summaryMonth,
      );
    }

    final matchingSession = runningSession?.activityId == currentActivity.id
        ? runningSession
        : null;

    return TimerScreen(
      activity: currentActivity,
      initialSession: matchingSession,
      saveActivity: saveActivity,
      saveRunningSession: saveRunningSession,
      clearRunningSession: clearRunningSession,
      saveSessionHistory: saveSessionHistory,
      completedOneMinuteDates: completedOneMinuteDates,
      comebackDates: comebackDates,
      isComeback: isComeback,
      initialSessionIsComeback: matchingSession == null
          ? false
          : runningSessionIsComeback,
      monthlyExceededDuration: monthlyExceededDuration,
      summaryMonth: summaryMonth,
    );
  }
}
