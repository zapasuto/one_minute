import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/models/session.dart';

void main() {
  final startedAt = DateTime(2026, 7, 7, 10);

  Session runningSession() {
    return Session(
      id: 'session-1',
      activityId: 'activity-1',
      startedAt: startedAt,
      endedAt: null,
    );
  }

  group('Session time calculations', () {
    test('does not complete one minute at 59 seconds', () {
      final session = runningSession();
      final now = startedAt.add(const Duration(seconds: 59));

      expect(session.hasCompletedOneMinute(now), isFalse);
      expect(session.exceededDuration(now), Duration.zero);
    });

    test('completes one minute at 60 seconds', () {
      final session = runningSession();
      final now = startedAt.add(const Duration(seconds: 60));

      expect(session.hasCompletedOneMinute(now), isTrue);
      expect(session.exceededDuration(now), Duration.zero);
    });

    test('exceeds one minute by 1 second at 61 seconds', () {
      final session = runningSession();
      final now = startedAt.add(const Duration(seconds: 61));

      expect(session.exceededDuration(now), const Duration(seconds: 1));
    });

    test('exceeds one minute by 60 seconds at 120 seconds', () {
      final session = runningSession();
      final now = startedAt.add(const Duration(seconds: 120));

      expect(session.exceededDuration(now), const Duration(seconds: 60));
    });

    test('running session uses the difference between now and startedAt', () {
      final session = runningSession();
      final now = startedAt.add(const Duration(seconds: 75));

      expect(session.elapsedDuration(now), const Duration(seconds: 75));
    });

    test('ended session uses endedAt and does not change when now changes', () {
      final endedAt = startedAt.add(const Duration(seconds: 90));
      final session = Session(
        id: 'session-1',
        activityId: 'activity-1',
        startedAt: startedAt,
        endedAt: endedAt,
      );
      final firstNow = startedAt.add(const Duration(minutes: 2));
      final laterNow = startedAt.add(const Duration(days: 1));

      expect(session.elapsedDuration(firstNow), const Duration(seconds: 90));
      expect(session.elapsedDuration(laterNow), const Duration(seconds: 90));
    });

    test('recordDate uses the start date when a session crosses midnight', () {
      final session = Session(
        id: 'session-1',
        activityId: 'activity-1',
        startedAt: DateTime(2026, 7, 7, 23, 59, 30),
        endedAt: DateTime(2026, 7, 8, 0, 10),
      );

      expect(session.recordDate, DateTime(2026, 7, 7));
    });
  });
}
