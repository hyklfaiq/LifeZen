import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../utils/app_helpers.dart';
import '../../utils/dates.dart';
import '../../widgets/common.dart';

/// Total sleep for each of the last 7 days (by wake-up day), oldest first.
List<(DateTime, Duration)> sleepWeek(List<SleepRecord> records, DateTime now) {
  return List.generate(7, (i) {
    final day = addDays(dayOf(now), i - 6);
    final total = records
        .where((r) => isSameDay(r.wakeTime, day))
        .fold(Duration.zero, (sum, r) => sum + r.duration);
    return (day, total);
  });
}

/// Seven columns against a goal line. Tap a column to read its value.
class SleepWeekChart extends StatefulWidget {
  const SleepWeekChart({
    super.key,
    required this.records,
    required this.goalHours,
    required this.now,
  });

  final List<SleepRecord> records;
  final int goalHours;
  final DateTime now;

  @override
  State<SleepWeekChart> createState() => _SleepWeekChartState();
}

class _SleepWeekChartState extends State<SleepWeekChart> {
  static const _plotHeight = 120.0;
  static const _labelHeight = 24.0;

  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final week = sleepWeek(widget.records, widget.now);
    final logged = week.where((d) => d.$2 > Duration.zero).toList();
    final selected = week
        .where((d) => _selected != null && isSameDay(d.$1, _selected!))
        .firstOrNull;

    final String caption;
    if (selected != null) {
      caption =
          '${formatDate(selected.$1, now: widget.now)}: '
          '${selected.$2 == Duration.zero ? 'nothing logged' : formatDuration(selected.$2)}';
    } else if (logged.isEmpty) {
      caption = 'Nothing logged in the last 7 days';
    } else {
      final total = logged.fold(Duration.zero, (sum, d) => sum + d.$2);
      caption =
          'Average ${formatDuration(total ~/ logged.length)} over '
          '${logged.length} logged ${logged.length == 1 ? 'day' : 'days'}';
    }

    final goalMinutes = widget.goalHours * 60;
    final top = max(
      goalMinutes * 1.2,
      week.map((d) => d.$2.inMinutes).reduce(max).toDouble(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(caption, style: mutedStyle(context, size: 14)),
        const SizedBox(height: 12),
        SizedBox(
          height: _plotHeight + _labelHeight,
          child: Stack(
            children: [
              Row(
                children: [
                  for (final (day, total) in week)
                    Expanded(child: _column(scheme, day, total, top)),
                  // Room for the goal label beside the plot.
                  const SizedBox(width: 48),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: _labelHeight + goalMinutes / top * _plotHeight - 8,
                child: IgnorePointer(
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(height: 2, color: scheme.outline),
                      ),
                      SizedBox(
                        width: 48,
                        height: 16,
                        child: Text(
                          'Goal ${widget.goalHours}h',
                          textAlign: TextAlign.right,
                          textScaler: TextScaler.noScaling,
                          style: mutedStyle(context, size: 11),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _column(ColorScheme scheme, DateTime day, Duration total, double top) {
    final isSelected = _selected != null && isSameDay(day, _selected!);
    final dim = _selected != null && !isSelected;
    final empty = total == Duration.zero;
    return Semantics(
      button: true,
      label:
          '${weekdayNames[day.weekday - 1]}, '
          '${empty ? 'nothing logged' : formatDuration(total)}',
      excludeSemantics: true,
      onTap: () => _toggle(day, isSelected),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _toggle(day, isSelected),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              width: 26,
              height: empty ? 2 : max(4.0, total.inMinutes / top * _plotHeight),
              decoration: BoxDecoration(
                color: empty
                    ? scheme.outlineVariant
                    : scheme.primary.withValues(alpha: dim ? 0.4 : 1),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
              ),
            ),
            SizedBox(
              height: _labelHeight,
              child: Center(
                child: Text(
                  weekdayNames[day.weekday - 1].substring(0, 3),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                    color: isSelected
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggle(DateTime day, bool isSelected) =>
      setState(() => _selected = isSelected ? null : day);
}
