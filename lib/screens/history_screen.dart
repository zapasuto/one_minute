import 'package:flutter/material.dart';
import 'package:one_minute/models/session.dart';
import 'package:one_minute/services/calendar_summary.dart';
import 'package:one_minute/utils/duration_formatter.dart';
import 'package:one_minute/widgets/completion_stamp.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.sessions, required this.today});

  final List<Session> sessions;
  final DateTime today;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const normalStampKey = Key('history-normal-completion-stamp');
  static const comebackStampKey = Key('history-comeback-completion-stamp');
  static const _weekdayLabels = ['月', '火', '水', '木', '金', '土', '日'];
  static const _stampSize = 28.0;

  late CalendarMonth _visibleMonth;

  @override
  void initState() {
    super.initState();
    _visibleMonth = CalendarSummary.currentMonth(widget.today);
  }

  @override
  void didUpdateWidget(HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentMonth = CalendarSummary.currentMonth(widget.today);
    final earliestMonth = CalendarSummary.earliestMonth(
      widget.sessions,
      widget.today,
    );

    if (_visibleMonth.isAfter(currentMonth)) {
      _visibleMonth = currentMonth;
    } else if (_visibleMonth.isBefore(earliestMonth)) {
      _visibleMonth = earliestMonth;
    }
  }

  void _goToPreviousMonth() {
    final earliestMonth = CalendarSummary.earliestMonth(
      widget.sessions,
      widget.today,
    );
    if (!CalendarSummary.canGoPrevious(
      visibleMonth: _visibleMonth,
      earliestMonth: earliestMonth,
    )) {
      return;
    }

    setState(() {
      _visibleMonth = _visibleMonth.previous;
    });
  }

  void _goToNextMonth() {
    if (!CalendarSummary.canGoNext(
      visibleMonth: _visibleMonth,
      today: widget.today,
    )) {
      return;
    }

    setState(() {
      _visibleMonth = _visibleMonth.next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final earliestMonth = CalendarSummary.earliestMonth(
      widget.sessions,
      widget.today,
    );
    final canGoPrevious = CalendarSummary.canGoPrevious(
      visibleMonth: _visibleMonth,
      earliestMonth: earliestMonth,
    );
    final canGoNext = CalendarSummary.canGoNext(
      visibleMonth: _visibleMonth,
      today: widget.today,
    );
    final dayStates = CalendarSummary.dayStates(
      sessions: widget.sessions,
      month: _visibleMonth,
      today: widget.today,
    );
    final monthlyExceededDuration = CalendarSummary.monthlyExceededDuration(
      sessions: widget.sessions,
      month: _visibleMonth,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('これまで')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MonthHeader(
                month: _visibleMonth,
                canGoPrevious: canGoPrevious,
                canGoNext: canGoNext,
                onPrevious: _goToPreviousMonth,
                onNext: _goToNextMonth,
              ),
              const SizedBox(height: 24),
              _buildWeekdayHeader(context),
              const SizedBox(height: 8),
              _CalendarGrid(
                month: _visibleMonth,
                dayStates: dayStates,
                today: widget.today,
              ),
              if (monthlyExceededDuration > Duration.zero) ...[
                const SizedBox(height: 24),
                Text(
                  '「1分だけ」のつもりで、'
                  '${formatMonthlyExceededDuration(monthlyExceededDuration)}'
                  '続けました。',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeekdayHeader(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;

    return Row(
      children: [
        for (final label in _weekdayLabels)
          Expanded(
            child: Center(child: Text(label, style: style)),
          ),
      ],
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
  });

  final CalendarMonth month;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: '前の月',
          onPressed: canGoPrevious ? onPrevious : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Text(
            '${month.year}年${month.month}月',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        IconButton(
          tooltip: '次の月',
          onPressed: canGoNext ? onNext : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.month,
    required this.dayStates,
    required this.today,
  });

  final CalendarMonth month;
  final Map<DateTime, CalendarDayState> dayStates;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final cells = <DateTime?>[
      for (var index = 0; index < month.leadingBlankCount; index++) null,
      for (var day = 1; day <= month.daysInMonth; day++)
        DateTime(month.year, month.month, day),
    ];

    while (cells.length % DateTime.daysPerWeek != 0) {
      cells.add(null);
    }

    return Column(
      children: [
        for (var index = 0; index < cells.length; index += DateTime.daysPerWeek)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final date in cells.skip(index).take(DateTime.daysPerWeek))
                  Expanded(
                    child: date == null
                        ? const SizedBox(height: 64)
                        : _CalendarDayCell(
                            date: date,
                            state: dayStates[date] ?? CalendarDayState.blank,
                            today: today,
                          ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.state,
    required this.today,
  });

  final DateTime date;
  final CalendarDayState state;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final future = date.isAfter(normalizedToday);
    final textStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: future ? Theme.of(context).colorScheme.onSurfaceVariant : null,
    );

    return Semantics(
      label: _semanticsLabel(),
      container: true,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${date.day}', style: textStyle),
              const SizedBox(height: 4),
              _buildStamp(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStamp() {
    switch (state) {
      case CalendarDayState.completed:
        return const CompletionStamp(
          key: _HistoryScreenState.normalStampKey,
          style: CompletionStampStyle.normal,
        );
      case CalendarDayState.comeback:
        return const CompletionStamp(
          key: _HistoryScreenState.comebackStampKey,
          style: CompletionStampStyle.comeback,
        );
      case CalendarDayState.blank:
        return const SizedBox(
          width: _HistoryScreenState._stampSize,
          height: _HistoryScreenState._stampSize,
        );
    }
  }

  String _semanticsLabel() {
    final dateLabel = '${date.month}月${date.day}日';
    switch (state) {
      case CalendarDayState.completed:
        return '$dateLabel、1分達成';
      case CalendarDayState.comeback:
        return '$dateLabel、おかえり。';
      case CalendarDayState.blank:
        return dateLabel;
    }
  }
}
