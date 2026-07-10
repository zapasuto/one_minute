import 'package:flutter/material.dart';
import 'package:one_minute/widgets/completion_stamp.dart';

class RecentCompletionStamps extends StatelessWidget {
  const RecentCompletionStamps({
    super.key,
    required this.completedOneMinuteDates,
    required this.comebackDates,
    required this.today,
  });

  static const stampKey = Key('recent-completion-stamp');
  static const normalStampKey = Key('normal-completion-stamp');
  static const comebackStampKey = Key('comeback-completion-stamp');
  static const _stampSize = 28.0;
  static const _weekdayLabels = ['月', '火', '水', '木', '金', '土', '日'];

  final Set<DateTime> completedOneMinuteDates;
  final Set<DateTime> comebackDates;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final dates = List<DateTime>.generate(7, (index) {
      final offset = 6 - index;
      return DateTime(
        normalizedToday.year,
        normalizedToday.month,
        normalizedToday.day - offset,
      );
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('この7日', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final date in dates) Expanded(child: _buildDay(context, date)),
          ],
        ),
      ],
    );
  }

  Widget _buildDay(BuildContext context, DateTime date) {
    final completed = completedOneMinuteDates.contains(date);
    final comeback = comebackDates.contains(date);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(_weekdayLabels[date.weekday - 1]),
        const SizedBox(height: 6),
        completed
            ? _buildStamp(comeback: comeback)
            : const SizedBox(width: _stampSize, height: _stampSize),
        const SizedBox(height: 6),
        Text('${date.day}'),
      ],
    );
  }

  Widget _buildStamp({required bool comeback}) {
    return SizedBox(
      key: stampKey,
      width: _stampSize,
      height: _stampSize,
      child: CompletionStamp(
        style: comeback
            ? CompletionStampStyle.comeback
            : CompletionStampStyle.normal,
        iconKey: comeback ? comebackStampKey : normalStampKey,
      ),
    );
  }
}
