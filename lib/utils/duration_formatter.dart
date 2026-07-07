String formatMonthlyExceededDuration(Duration duration) {
  final totalSeconds = duration.inSeconds;

  if (totalSeconds < 60) {
    return '$totalSeconds秒';
  }

  if (totalSeconds < Duration.secondsPerHour) {
    final minutes = totalSeconds ~/ Duration.secondsPerMinute;
    final seconds = totalSeconds % Duration.secondsPerMinute;
    return seconds == 0 ? '$minutes分' : '$minutes分$seconds秒';
  }

  final hours = totalSeconds ~/ Duration.secondsPerHour;
  final minutes =
      (totalSeconds % Duration.secondsPerHour) ~/ Duration.secondsPerMinute;
  return minutes == 0 ? '$hours時間' : '$hours時間$minutes分';
}
