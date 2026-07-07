import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/services/session_summary.dart';

void main() {
  Session endedSession({
    required String id,
    required DateTime startedAt,
    required Duration duration,
  }) {
    return Session(
      id: id,
      activityId: 'activity-1',
      startedAt: startedAt,
      endedAt: startedAt.add(duration),
    );
  }

  group('SessionSummary.completedOneMinuteDates', () {
    test('Sessionが0件なら空Setを返す', () {
      expect(SessionSummary.completedOneMinuteDates(const []), isEmpty);
    });

    test('59秒の終了Sessionは達成日に含めない', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(seconds: 59),
      );

      expect(SessionSummary.completedOneMinuteDates([session]), isEmpty);
    });

    test('60秒の終了SessionはrecordDateを含める', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(seconds: 60),
      );

      expect(SessionSummary.completedOneMinuteDates([session]), {
        DateTime(2026, 7, 7),
      });
    });

    test('60秒を超える終了SessionもrecordDateを含める', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 8, 10),
        duration: const Duration(minutes: 3),
      );

      expect(SessionSummary.completedOneMinuteDates([session]), {
        DateTime(2026, 7, 8),
      });
    });

    test('同じ日に複数の達成Sessionがあっても日付は1件', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 7, 8),
          duration: const Duration(minutes: 5),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 7, 20),
          duration: const Duration(minutes: 2),
        ),
      ];

      expect(SessionSummary.completedOneMinuteDates(sessions), {
        DateTime(2026, 7, 7),
      });
    });

    test('日付をまたぐ達成Sessionは開始日のrecordDateだけを含める', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 23, 59),
        duration: const Duration(minutes: 3),
      );

      final dates = SessionSummary.completedOneMinuteDates([session]);

      expect(dates, {DateTime(2026, 7, 7)});
      expect(dates, isNot(contains(DateTime(2026, 7, 8))));
    });

    test('endedAtがnullの実行中Sessionは無視する', () {
      final session = Session(
        id: 'session-1',
        activityId: 'activity-1',
        startedAt: DateTime(2026, 7, 7, 10),
        endedAt: null,
      );

      expect(SessionSummary.completedOneMinuteDates([session]), isEmpty);
    });
  });
}
