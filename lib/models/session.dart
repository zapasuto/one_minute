class Session {
  const Session({
    required this.id,
    required this.activityId,
    required this.startedAt,
    required this.endedAt,
  });

  final String id;
  final String activityId;
  final DateTime startedAt;
  final DateTime? endedAt;

  Duration elapsedDuration(DateTime now) {
    return (endedAt ?? now).difference(startedAt);
  }

  bool hasCompletedOneMinute(DateTime now) {
    return elapsedDuration(now) >= const Duration(seconds: 60);
  }

  Duration exceededDuration(DateTime now) {
    final exceeded = elapsedDuration(now) - const Duration(seconds: 60);
    return exceeded.isNegative ? Duration.zero : exceeded;
  }

  DateTime get recordDate {
    return DateTime(startedAt.year, startedAt.month, startedAt.day);
  }
}
