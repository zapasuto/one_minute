import 'package:flutter/material.dart';
import 'package:one_minute/models/activity.dart';
import 'package:one_minute/screens/activity_edit_screen.dart';
import 'package:one_minute/screens/timer_screen.dart';
import 'package:one_minute/services/activity_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final activity = await ActivityStorage().loadActivity();
  runApp(MyApp(activity: activity));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.activity, this.saveActivity});

  final Activity? activity;
  final Future<void> Function(Activity activity)? saveActivity;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '1分だけ！',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
      ),
      home: activity != null && activity!.isActive
          ? TimerScreen(activity: activity!, saveActivity: saveActivity)
          : ActivityEditScreen(saveActivity: saveActivity),
    );
  }
}
