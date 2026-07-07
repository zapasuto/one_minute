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

  group('SessionSummary.comebackDates', () {
    test('履歴0件なら空Setを返す', () {
      expect(SessionSummary.comebackDates(const []), isEmpty);
    });

    test('running Sessionは無視する', () {
      final session = Session(
        id: 'session-1',
        activityId: 'activity-1',
        startedAt: DateTime(2026, 7, 5, 10),
        endedAt: null,
      );

      expect(SessionSummary.comebackDates([session]), isEmpty);
    });

    test('最初の活動日は復帰日にしない', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 1, 10),
        duration: const Duration(minutes: 2),
      );

      expect(SessionSummary.comebackDates([session]), isEmpty);
    });

    test('連続する活動日は復帰日にしない', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(minutes: 2),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 2, 10),
          duration: const Duration(minutes: 2),
        ),
      ];

      expect(SessionSummary.comebackDates(sessions), isEmpty);
    });

    test('1日空白を挟んだ活動日を復帰日にする', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(minutes: 2),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 3, 10),
          duration: const Duration(minutes: 2),
        ),
      ];

      expect(SessionSummary.comebackDates(sessions), {DateTime(2026, 7, 3)});
    });

    test('複数の復帰日を導出する', () {
      final activityDays = [1, 2, 5, 7];
      final sessions = [
        for (final day in activityDays)
          endedSession(
            id: 'session-$day',
            startedAt: DateTime(2026, 7, day, 10),
            duration: const Duration(minutes: 2),
          ),
      ];

      expect(SessionSummary.comebackDates(sessions), {
        DateTime(2026, 7, 5),
        DateTime(2026, 7, 7),
      });
    });

    test('1分未満Sessionも活動日の並びに含める', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(minutes: 2),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 5, 10),
          duration: const Duration(seconds: 10),
        ),
        endedSession(
          id: 'session-3',
          startedAt: DateTime(2026, 7, 6, 10),
          duration: const Duration(minutes: 2),
        ),
      ];

      expect(SessionSummary.comebackDates(sessions), {DateTime(2026, 7, 5)});
    });

    test('同日複数Sessionを1活動日として扱う', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(minutes: 2),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 5, 8),
          duration: const Duration(seconds: 10),
        ),
        endedSession(
          id: 'session-3',
          startedAt: DateTime(2026, 7, 5, 20),
          duration: const Duration(minutes: 2),
        ),
      ];

      expect(SessionSummary.comebackDates(sessions), {DateTime(2026, 7, 5)});
    });

    test('日付またぎSessionはrecordDateを使う', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(minutes: 2),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 5, 23, 59),
          duration: const Duration(minutes: 3),
        ),
      ];

      expect(SessionSummary.comebackDates(sessions), {DateTime(2026, 7, 5)});
      expect(
        SessionSummary.comebackDates(sessions),
        isNot(contains(DateTime(2026, 7, 6))),
      );
    });
  });

  group('SessionSummary.monthlyExceededDuration', () {
    final july = DateTime(2026, 7);

    test('履歴0件ならDuration.zeroを返す', () {
      expect(
        SessionSummary.monthlyExceededDuration(const [], july),
        Duration.zero,
      );
    });

    test('running Sessionは無視する', () {
      final session = Session(
        id: 'session-1',
        activityId: 'activity-1',
        startedAt: DateTime(2026, 7, 7, 10),
        endedAt: null,
      );

      expect(
        SessionSummary.monthlyExceededDuration([session], july),
        Duration.zero,
      );
    });

    test('59秒Sessionの1分の先は0秒', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(seconds: 59),
      );

      expect(
        SessionSummary.monthlyExceededDuration([session], july),
        Duration.zero,
      );
    });

    test('60秒Sessionの1分の先は0秒', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(seconds: 60),
      );

      expect(
        SessionSummary.monthlyExceededDuration([session], july),
        Duration.zero,
      );
    });

    test('61秒Sessionの1分の先は1秒', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(seconds: 61),
      );

      expect(
        SessionSummary.monthlyExceededDuration([session], july),
        const Duration(seconds: 1),
      );
    });

    test('5分Sessionの1分の先は4分', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(minutes: 5),
      );

      expect(
        SessionSummary.monthlyExceededDuration([session], july),
        const Duration(minutes: 4),
      );
    });

    test('複数Sessionの1分の先を合計する', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 7, 10),
          duration: const Duration(seconds: 61),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 8, 10),
          duration: const Duration(minutes: 5),
        ),
      ];

      expect(
        SessionSummary.monthlyExceededDuration(sessions, july),
        const Duration(minutes: 4, seconds: 1),
      );
    });

    test('対象月以外のSessionは除外する', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 8, 1, 10),
        duration: const Duration(minutes: 5),
      );

      expect(
        SessionSummary.monthlyExceededDuration([session], july),
        Duration.zero,
      );
    });

    test('年が異なる同月番号を含めない', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2025, 7, 7, 10),
        duration: const Duration(minutes: 5),
      );

      expect(
        SessionSummary.monthlyExceededDuration([session], july),
        Duration.zero,
      );
    });

    test('日付またぎSessionはrecordDateの月へ集計する', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 31, 23, 59),
        duration: const Duration(minutes: 6),
      );

      expect(
        SessionSummary.monthlyExceededDuration([session], july),
        const Duration(minutes: 5),
      );
      expect(
        SessionSummary.monthlyExceededDuration([session], DateTime(2026, 8)),
        Duration.zero,
      );
    });

    test('1分未満Sessionと達成Sessionが混在しても正しく合計する', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 7, 10),
          duration: const Duration(seconds: 42),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 8, 10),
          duration: const Duration(minutes: 3),
        ),
      ];

      expect(
        SessionSummary.monthlyExceededDuration(sessions, july),
        const Duration(minutes: 2),
      );
    });
  });

  group('SessionSummary.isComeback', () {
    final today = DateTime(2026, 7, 7);

    test('履歴0件は復帰ではない', () {
      expect(SessionSummary.isComeback(const [], today), isFalse);
    });

    test('running Sessionだけなら復帰ではない', () {
      final session = Session(
        id: 'session-1',
        activityId: 'activity-1',
        startedAt: DateTime(2026, 7, 1, 10),
        endedAt: null,
      );

      expect(SessionSummary.isComeback([session], today), isFalse);
    });

    test('昨日活動していれば復帰ではない', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 6, 10),
        duration: const Duration(seconds: 10),
      );

      expect(SessionSummary.isComeback([session], today), isFalse);
    });

    test('一昨日が最後の活動日なら復帰', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 5, 10),
        duration: const Duration(seconds: 10),
      );

      expect(SessionSummary.isComeback([session], today), isTrue);
    });

    test('1分未満の終了Sessionも活動日として扱う', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 1, 10),
        duration: const Duration(seconds: 59),
      );

      expect(SessionSummary.isComeback([session], today), isTrue);
    });

    test('同日の複数Sessionを1活動日として扱う', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 5, 8),
          duration: const Duration(seconds: 10),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 5, 20),
          duration: const Duration(seconds: 20),
        ),
      ];

      expect(SessionSummary.isComeback(sessions, today), isTrue);
    });

    test('日付またぎSessionはrecordDateの開始日を使う', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 5, 23, 59),
        duration: const Duration(minutes: 3),
      );

      expect(SessionSummary.isComeback([session], today), isTrue);
    });

    test('today自身のSessionしかない場合は復帰ではない', () {
      final session = endedSession(
        id: 'session-1',
        startedAt: DateTime(2026, 7, 7, 10),
        duration: const Duration(minutes: 2),
      );

      expect(SessionSummary.isComeback([session], today), isFalse);
    });

    test('今日のSessionがあっても以前の空白期間から復帰を導出する', () {
      final sessions = [
        endedSession(
          id: 'session-1',
          startedAt: DateTime(2026, 7, 1, 10),
          duration: const Duration(seconds: 10),
        ),
        endedSession(
          id: 'session-2',
          startedAt: DateTime(2026, 7, 7, 10),
          duration: const Duration(minutes: 2),
        ),
      ];

      expect(SessionSummary.isComeback(sessions, today), isTrue);
    });
  });
}
