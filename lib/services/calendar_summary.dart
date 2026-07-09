import 'package:one_minute/models/session.dart';
import 'package:one_minute/services/session_summary.dart';

enum CalendarDayState { blank, completed, comeback }

class CalendarMonth implements Comparable<CalendarMonth> {
  const CalendarMonth({required this.year, required this.month})
    : assert(month >= 1 && month <= 12);

  factory CalendarMonth.fromDateTime(DateTime dateTime) {
    return CalendarMonth(year: dateTime.year, month: dateTime.month);
  }

  final int year;
  final int month;

  DateTime get firstDay {
    return DateTime(year, month);
  }

  CalendarMonth get previous {
    return CalendarMonth.fromDateTime(DateTime(year, month - 1));
  }

  CalendarMonth get next {
    return CalendarMonth.fromDateTime(DateTime(year, month + 1));
  }

  int get daysInMonth {
    return DateTime(year, month + 1, 0).day;
  }

  int get leadingBlankCount {
    return firstDay.weekday - DateTime.monday;
  }

  @override
  int compareTo(CalendarMonth other) {
    final yearComparison = year.compareTo(other.year);
    if (yearComparison != 0) {
      return yearComparison;
    }
    return month.compareTo(other.month);
  }

  bool isBefore(CalendarMonth other) {
    return compareTo(other) < 0;
  }

  bool isAfter(CalendarMonth other) {
    return compareTo(other) > 0;
  }

  @override
  bool operator ==(Object other) {
    return other is CalendarMonth && year == other.year && month == other.month;
  }

  @override
  int get hashCode {
    return Object.hash(year, month);
  }

  @override
  String toString() {
    return '$year-${month.toString().padLeft(2, '0')}';
  }
}

class CalendarSummary {
  const CalendarSummary._();

  static CalendarMonth currentMonth(DateTime today) {
    return CalendarMonth.fromDateTime(today);
  }

  static CalendarMonth earliestMonth(
    Iterable<Session> sessions,
    DateTime today,
  ) {
    final current = currentMonth(today);
    final recordMonths = SessionSummary.activityDates(
      sessions,
    ).map(CalendarMonth.fromDateTime);

    if (recordMonths.isEmpty) {
      return current;
    }

    final earliest = recordMonths.reduce(
      (earliest, month) => month.isBefore(earliest) ? month : earliest,
    );

    return earliest.isAfter(current) ? current : earliest;
  }

  static bool canGoPrevious({
    required CalendarMonth visibleMonth,
    required CalendarMonth earliestMonth,
  }) {
    return visibleMonth.isAfter(earliestMonth);
  }

  static bool canGoNext({
    required CalendarMonth visibleMonth,
    required DateTime today,
  }) {
    return visibleMonth.isBefore(currentMonth(today));
  }

  static Map<DateTime, CalendarDayState> dayStates({
    required Iterable<Session> sessions,
    required CalendarMonth month,
    required DateTime today,
  }) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final completedDates = SessionSummary.completedOneMinuteDates(sessions);
    final comebackDates = SessionSummary.comebackDates(sessions);
    final states = <DateTime, CalendarDayState>{};

    for (var day = 1; day <= month.daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      states[date] = _dayState(
        date: date,
        today: normalizedToday,
        completedDates: completedDates,
        comebackDates: comebackDates,
      );
    }

    return states;
  }

  static Duration monthlyExceededDuration({
    required Iterable<Session> sessions,
    required CalendarMonth month,
  }) {
    return SessionSummary.monthlyExceededDuration(sessions, month.firstDay);
  }

  static CalendarDayState _dayState({
    required DateTime date,
    required DateTime today,
    required Set<DateTime> completedDates,
    required Set<DateTime> comebackDates,
  }) {
    if (date.isAfter(today) || !completedDates.contains(date)) {
      return CalendarDayState.blank;
    }

    if (comebackDates.contains(date)) {
      return CalendarDayState.comeback;
    }

    return CalendarDayState.completed;
  }
}
