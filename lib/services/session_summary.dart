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
}
