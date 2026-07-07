import 'package:flutter/material.dart';

class RecentCompletionStamps extends StatelessWidget {
  const RecentCompletionStamps({
    super.key,
    required this.completedOneMinuteDates,
    required this.today,
  });

  static const stampKey = Key('recent-completion-stamp');
  static const _stampSize = 28.0;
  static const _weekdayLabels = ['月', '火', '水', '木', '金', '土', '日'];

  final Set<DateTime> completedOneMinuteDates;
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(_weekdayLabels[date.weekday - 1]),
        const SizedBox(height: 6),
        completed
            ? Container(
                key: stampKey,
                width: _stampSize,
                height: _stampSize,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.check,
                  size: 18,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              )
            : const SizedBox(width: _stampSize, height: _stampSize),
        const SizedBox(height: 6),
        Text('${date.day}'),
      ],
    );
  }
}
