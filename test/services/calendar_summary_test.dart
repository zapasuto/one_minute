import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/services/calendar_summary.dart';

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

  Session runningSession({required String id, required DateTime startedAt}) {
    return Session(
      id: id,
      activityId: 'activity-1',
      startedAt: startedAt,
      endedAt: null,
    );
  }

  group('CalendarMonth', () {
    test('月の日数をうるう年も含めて計算する', () {
      expect(const CalendarMonth(year: 2026, month: 1).daysInMonth, 31);
      expect(const CalendarMonth(year: 2026, month: 4).daysInMonth, 30);
      expect(const CalendarMonth(year: 2024, month: 2).daysInMonth, 29);
      expect(const CalendarMonth(year: 2025, month: 2).daysInMonth, 28);
    });

    test('月曜始まりのleading blankを計算する', () {
      expect(const CalendarMonth(year: 2026, month: 6).leadingBlankCount, 0);
      expect(const CalendarMonth(year: 2026, month: 9).leadingBlankCount, 1);
      expect(const CalendarMonth(year: 2026, month: 2).leadingBlankCount, 6);
    });

    test('年またぎのpreviousとnextを扱う', () {
      expect(
        const CalendarMonth(year: 2026, month: 1).previous,
        const CalendarMonth(year: 2025, month: 12),
      );
      expect(
        const CalendarMonth(year: 2026, month: 12).next,
        const CalendarMonth(year: 2027, month: 1),
      );
    });
  });

  group('CalendarSummary.dayStates', () {
    final july = const CalendarMonth(year: 2026, month: 7);
    final today = DateTime(2026, 7, 9);

    Map<DateTime, CalendarDayState> states(Iterable<Session> sessions) {
      return CalendarSummary.dayStates(
        sessions: sessions,
        month: july,
        today: today,
      );
    }

    test('Sessionがない日はblank', () {
      final result = states(const []);

      expect(result.length, 31);
      expect(result[DateTime(2026, 7, 7)], CalendarDayState.blank);
    });

    test('59秒の終了Sessionはvisible stateをblankにする', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(seconds: 59),
      );

      expect(states([session])[DateTime(2026, 7, 7)], CalendarDayState.blank);
    });

    test('60秒の終了Sessionはcompleted', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(seconds: 60),
      );

      expect(
        states([session])[DateTime(2026, 7, 7)],
        CalendarDayState.completed,
      );
    });

    test('61秒の終了Sessionはcompleted', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(seconds: 61),
      );

      expect(
        states([session])[DateTime(2026, 7, 7)],
        CalendarDayState.completed,
      );
    });

    test('42秒と75秒の同日Sessionはcompleted', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 7, 8),
          duration: const Duration(seconds: 42),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 7, 20),
          duration: const Duration(seconds: 75),
        ),
      ];

      expect(
        states(sessions)[DateTime(2026, 7, 7)],
        CalendarDayState.completed,
      );
    });

    test('同じ日に複数の達成Sessionがあっても1日分のstateだけを返す', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 7, 8),
          duration: const Duration(seconds: 75),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 7, 20),
          duration: const Duration(minutes: 3),
        ),
      ];

      final result = states(sessions);

      expect(result[DateTime(2026, 7, 7)], CalendarDayState.completed);
      expect(result.keys.where((date) => date == DateTime(2026, 7, 7)), [
        DateTime(2026, 7, 7),
      ]);
    });

    test('completedかつcomebackならcomebackを優先する', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 75),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 4, 10),
          duration: const Duration(seconds: 75),
        ),
      ];

      expect(states(sessions)[DateTime(2026, 7, 4)], CalendarDayState.comeback);
    });

    test('最初の活動日はcomebackではなくcompletedにする', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 4, 10),
        duration: const Duration(seconds: 75),
      );

      expect(
        states([session])[DateTime(2026, 7, 4)],
        CalendarDayState.completed,
      );
    });

    test('連続する活動日はcomebackではなくcompletedにする', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 75),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 2, 10),
          duration: const Duration(seconds: 75),
        ),
      ];

      expect(
        states(sessions)[DateTime(2026, 7, 2)],
        CalendarDayState.completed,
      );
    });

    test('復帰日でも1分未満ならvisible stateはblank', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 75),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 5, 10),
          duration: const Duration(seconds: 10),
        ),
      ];

      expect(states(sessions)[DateTime(2026, 7, 5)], CalendarDayState.blank);
    });

    test('1分未満の前日活動は復帰判定の活動日として扱う', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 75),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 5, 10),
          duration: const Duration(seconds: 10),
        ),
        endedSession(
          id: 'session-3',
          startedAt: DateTime(2026, 7, 6, 10),
          duration: const Duration(seconds: 75),
        ),
      ];

      expect(
        states(sessions)[DateTime(2026, 7, 6)],
        CalendarDayState.completed,
      );
    });

    test('日付またぎSessionは開始日のrecordDateにstateを付ける', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 31, 23, 59, 30),
        duration: const Duration(minutes: 3),
      );
      final result = CalendarSummary.dayStates(
        sessions: [session],
        month: july,
        today: DateTime(2026, 8, 1),
      );

      expect(result[DateTime(2026, 7, 31)], CalendarDayState.completed);
    });

    test('未来日の達成Sessionはcompletedを表示しない', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 10, 10),
        duration: const Duration(seconds: 75),
      );

      expect(states([session])[DateTime(2026, 7, 10)], CalendarDayState.blank);
    });

    test('未来日の復帰Sessionはcomebackを表示しない', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 75),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 10, 10),
          duration: const Duration(seconds: 75),
        ),
      ];

      expect(states(sessions)[DateTime(2026, 7, 10)], CalendarDayState.blank);
    });
  });

  group('CalendarSummary month bounds', () {
    final today = DateTime(2026, 7, 9);

    test('履歴が空ならearliest monthはcurrent month', () {
      expect(
        CalendarSummary.earliestMonth(const [], today),
        const CalendarMonth(year: 2026, month: 7),
      );
    });

    test('最古の終了SessionのrecordDate月をearliest monthにする', () {
      final sessions = [
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 75),
        ),
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 5, 20, 10),
          duration: const Duration(seconds: 75),
        ),
      ];

      expect(
        CalendarSummary.earliestMonth(sessions, today),
        const CalendarMonth(year: 2026, month: 5),
      );
    });

    test('running Sessionはearliest monthで無視する', () {
      final sessions = [
        runningSession(id: 'session-1', startedAt: DateTime(2026, 5, 20, 10)),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 75),
        ),
      ];

      expect(
        CalendarSummary.earliestMonth(sessions, today),
        const CalendarMonth(year: 2026, month: 7),
      );
    });

    test('日付またぎSessionは開始月をearliest monthにする', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 6, 30, 23, 59),
        duration: const Duration(minutes: 3),
      );

      expect(
        CalendarSummary.earliestMonth([session], today),
        const CalendarMonth(year: 2026, month: 6),
      );
    });

    test('future historyだけならearliest monthはcurrent monthに留める', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 8, 1, 10),
        duration: const Duration(seconds: 75),
      );

      expect(
        CalendarSummary.earliestMonth([session], today),
        const CalendarMonth(year: 2026, month: 7),
      );
    });

    test('earliest monthではprevious不可、後の月ではprevious可', () {
      expect(
        CalendarSummary.canGoPrevious(
          visibleMonth: const CalendarMonth(year: 2026, month: 5),
          earliestMonth: const CalendarMonth(year: 2026, month: 5),
        ),
        isFalse,
      );
      expect(
        CalendarSummary.canGoPrevious(
          visibleMonth: const CalendarMonth(year: 2026, month: 6),
          earliestMonth: const CalendarMonth(year: 2026, month: 5),
        ),
        isTrue,
      );
    });

    test('current monthではnext不可、過去月ではnext可', () {
      expect(
        CalendarSummary.canGoNext(
          visibleMonth: const CalendarMonth(year: 2026, month: 7),
          today: today,
        ),
        isFalse,
      );
      expect(
        CalendarSummary.canGoNext(
          visibleMonth: const CalendarMonth(year: 2026, month: 6),
          today: today,
        ),
        isTrue,
      );
    });

    test('未来月ではnext不可', () {
      expect(
        CalendarSummary.canGoNext(
          visibleMonth: const CalendarMonth(year: 2026, month: 8),
          today: today,
        ),
        isFalse,
      );
    });

    test('年境界をまたいでもnavigation boundsを判定する', () {
      expect(
        CalendarSummary.canGoPrevious(
          visibleMonth: const CalendarMonth(year: 2026, month: 1),
          earliestMonth: const CalendarMonth(year: 2025, month: 12),
        ),
        isTrue,
      );
      expect(
        CalendarSummary.canGoNext(
          visibleMonth: const CalendarMonth(year: 2025, month: 12),
          today: DateTime(2026, 1, 9),
        ),
        isTrue,
      );
    });
  });

  group('CalendarSummary.monthlyExceededDuration', () {
    test('既存のmonthlyExceededDuration semanticsを再利用する', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 7, 10),
          duration: const Duration(seconds: 59),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 8, 10),
          duration: const Duration(seconds: 60),
        ),
        endedSession(
          id: 'session-3',
          startedAt: DateTime(2026, 7, 9, 10),
          duration: const Duration(seconds: 61),
        ),
        endedSession(
          id: 'session-4',
          startedAt: DateTime(2026, 7, 31, 23, 59),
          duration: const Duration(minutes: 3),
        ),
        endedSession(
          id: 'session-5',
          startedAt: DateTime(2026, 8, 1, 10),
          duration: const Duration(minutes: 5),
        ),
      ];

      expect(
        CalendarSummary.monthlyExceededDuration(
          sessions: sessions,
          month: const CalendarMonth(year: 2026, month: 7),
        ),
        const Duration(minutes: 2, seconds: 1),
      );
    });
  });
}
