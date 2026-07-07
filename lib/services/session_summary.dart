import 'package:one_minute/models/session.dart';

class SessionSummary {
  static Set<DateTime> activityDates(Iterable<Session> sessions) {
    return {
      for (final session in sessions)
        if (session.endedAt != null) session.recordDate,
    };
  }

  static Set<DateTime> completedOneMinuteDates(Iterable<Session> sessions) {
    final completedDates = <DateTime>{};

    for (final session in sessions) {
      final endedAt = session.endedAt;
      if (endedAt == null) {
        continue;
      }

      if (session.hasCompletedOneMinute(endedAt)) {
        completedDates.add(session.recordDate);
      }
    }

    return completedDates;
  }

  static Set<DateTime> comebackDates(Iterable<Session> sessions) {
    final sortedActivityDates = activityDates(sessions).toList()..sort();
    final dates = <DateTime>{};

    for (var index = 1; index < sortedActivityDates.length; index++) {
      final previousDate = sortedActivityDates[index - 1];
      final currentDate = sortedActivityDates[index];
      if (_hasBlankDayBetween(previousDate, currentDate)) {
        dates.add(currentDate);
      }
    }

    return dates;
  }

  static Duration monthlyExceededDuration(
    Iterable<Session> sessions,
    DateTime month,
  ) {
    var total = Duration.zero;

    for (final session in sessions) {
      final endedAt = session.endedAt;
      if (endedAt == null) {
        continue;
      }

      final recordDate = session.recordDate;
      if (recordDate.year == month.year && recordDate.month == month.month) {
        total += session.exceededDuration(endedAt);
      }
    }

    return total;
  }

  static bool isComeback(Iterable<Session> sessions, DateTime today) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final previousActivityDates = activityDates(
      sessions,
    ).where((date) => date.isBefore(normalizedToday));

    if (previousActivityDates.isEmpty) {
      return false;
    }

    final lastActivityDate = previousActivityDates.reduce(
      (latest, date) => date.isAfter(latest) ? date : latest,
    );

    return _hasBlankDayBetween(lastActivityDate, normalizedToday);
  }

  static bool _hasBlankDayBetween(DateTime previousDate, DateTime nextDate) {
    final dayAfterPrevious = DateTime(
      previousDate.year,
      previousDate.month,
      previousDate.day + 1,
    );
    return nextDate.isAfter(dayAfterPrevious);
  }
}
