import 'package:flutter/material.dart';

import '../../utils/dates.dart';
import '../../widgets/common.dart';

class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.selected,
    required this.today,
    required this.firstDayOfWeek,
    required this.taskDays,
    required this.examDays,
    required this.onMonthChanged,
    required this.onSelected,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final int firstDayOfWeek;

  /// Days to mark, as [dayKey]s.
  final Set<String> taskDays;
  final Set<String> examDays;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final blanks = (first.weekday - firstDayOfWeek + 7) % 7;
    final count = DateTime(month.year, month.month + 1, 0).day;

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () =>
                  onMonthChanged(DateTime(month.year, month.month - 1)),
              tooltip: 'Previous month',
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                monthLabel(month),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              onPressed: () =>
                  onMonthChanged(DateTime(month.year, month.month + 1)),
              tooltip: 'Next month',
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final day in orderedWeekdays(firstDayOfWeek))
              Expanded(
                child: Text(
                  weekdayNames[day - 1].substring(0, 3),
                  textAlign: TextAlign.center,
                  style: mutedStyle(context, size: 13),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var start = -blanks; start < count; start += 7)
          Row(
            children: [
              for (var i = start; i < start + 7; i++)
                Expanded(
                  child: i < 0 || i >= count
                      ? const SizedBox(height: 44)
                      : _day(context, addDays(first, i)),
                ),
            ],
          ),
      ],
    );
  }

  Widget _day(BuildContext context, DateTime date) {
    final scheme = Theme.of(context).colorScheme;
    final isSelected = isSameDay(date, selected);
    final isToday = isSameDay(date, today);
    final hasTask = taskDays.contains(dayKey(date));
    final hasExam = examDays.contains(dayKey(date));
    final ink = isSelected ? scheme.onPrimary : scheme.onSurface;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${date.day} ${monthNames[date.month - 1]}'
          '${hasTask ? ', has tasks' : ''}${hasExam ? ', has an exam' : ''}',
      excludeSemantics: true,
      onTap: () => onSelected(date),
      child: InkResponse(
        onTap: () => onSelected(date),
        radius: 24,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? scheme.primary : null,
                border: isToday && !isSelected
                    ? Border.all(color: scheme.primary, width: 2)
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    '${date.day}',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  Positioned(
                    bottom: 4,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (hasTask) _mark(ink, 5),
                        // Exams are a longer bar.
                        if (hasExam) _mark(ink, 14),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mark(Color color, double width) => Container(
    width: width,
    height: 5,
    margin: const EdgeInsets.symmetric(horizontal: 1),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}
