import 'package:one_minute/models/session.dart';

class SessionSummary {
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

  static bool isComeback(Iterable<Session> sessions, DateTime today) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final activityDates = <DateTime>{};

    for (final session in sessions) {
      if (session.endedAt == null) {
        continue;
      }

      final activityDate = session.recordDate;
      if (activityDate.isBefore(normalizedToday)) {
        activityDates.add(activityDate);
      }
    }

    if (activityDates.isEmpty) {
      return false;
    }

    final lastActivityDate = activityDates.reduce(
      (latest, date) => date.isAfter(latest) ? date : latest,
    );
    final comebackThreshold = DateTime(
      normalizedToday.year,
      normalizedToday.month,
      normalizedToday.day - 2,
    );

    return !lastActivityDate.isAfter(comebackThreshold);
  }
}
