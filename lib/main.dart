import 'package:flutter/material.dart';
import 'package:one_minute/models/activity.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/screens/activity_edit_screen.dart';
import 'package:one_minute/screens/timer_screen.dart';
import 'package:one_minute/services/activity_storage.dart';
import 'package:one_minute/services/running_session_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final activityStorage = ActivityStorage();
  final runningSessionStorage = RunningSessionStorage();
  final activity = await activityStorage.loadActivity();
  final runningSession = await runningSessionStorage.loadRunningSession();
  runApp(MyApp(activity: activity, runningSession: runningSession));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.activity,
    this.runningSession,
    this.saveActivity,
    this.saveRunningSession,
    this.clearRunningSession,
    this.saveSessionHistory,
  });

  final Activity? activity;
  final Session? runningSession;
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
    );
  }
}
