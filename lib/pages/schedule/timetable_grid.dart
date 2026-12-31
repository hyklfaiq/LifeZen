import 'package:flutter/material.dart';

import '../../app/candy.dart';
import '../../models/models.dart';
import '../../utils/app_helpers.dart';
import '../../utils/dates.dart';
import '../../utils/schedule_colors.dart';
import '../../utils/schedule_lookup.dart';

/// Weekly timetable at a fixed size.
///
/// With [now] set, the header shows this week's dates and a line marks the
/// current time. Leave it null for an exported image that fits any week.
class TimetableGrid extends StatelessWidget {
  TimetableGrid({
    super.key,
    required List<ScheduleItem> schedule,
    required this.firstDayOfWeek,
    required this.dayWidth,
    required this.compact,
    this.now,
    this.onTap,
  }) : items = schedule.where((item) => item.hasTime).toList(),
       _colors = subjectColors(schedule);

  static const timeWidth = 46.0;
  static const _headerHeight = 52.0;
  static const _hourHeight = 72.0;

  final List<ScheduleItem> items;
  final Map<String, Candy> _colors;
  final int firstDayOfWeek;
  final double dayWidth;

  /// Shows only the course code, for narrow columns.
  final bool compact;
  final DateTime? now;
  final ValueChanged<ScheduleItem>? onTap;

  late final int _firstHour = items.fold(
    8,
    (hour, item) => item.time.hour < hour ? item.time.hour : hour,
  );
  late final int _lastHour = items.fold(18, (hour, item) {
    final end = (minutesOf(item.endTime) + 59) ~/ 60;
    return end > hour ? end : hour;
  });

  double get _gridHeight => (_lastHour - _firstHour) * _hourHeight;
  Size get size =>
      Size(timeWidth + dayWidth * 7, _headerHeight + _gridHeight + 12);

  double _top(int minutes) => (minutes - _firstHour * 60) / 60 * _hourHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final days = orderedWeekdays(firstDayOfWeek);

    return Container(
      width: size.width,
      height: size.height,
      color: scheme.surface,
      child: Column(
        children: [
          _header(context, days),
          SizedBox(
            height: _gridHeight + 12,
            child: Stack(
              children: [
                for (var hour = _firstHour; hour <= _lastHour; hour++)
                  _hourLine(scheme, hour),
                for (final (column, day) in days.indexed)
                  ..._dayCards(context, column, day),
                if (now != null) ..._nowLine(scheme, days),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, List<int> days) {
    final scheme = Theme.of(context).colorScheme;
    final weekStart = now == null ? null : startOfWeek(now!, firstDayOfWeek);
    return SizedBox(
      height: _headerHeight,
      child: Row(
        children: [
          const SizedBox(width: timeWidth),
          for (final (column, day) in days.indexed)
            SizedBox(
              width: dayWidth,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekdayNames[day - 1].substring(0, 3),
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (weekStart != null)
                    Container(
                      width: 28,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: day == now!.weekday ? scheme.primary : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${addDays(weekStart, column).day}',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: day == now!.weekday
                              ? scheme.onPrimary
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _hourLine(ColorScheme scheme, int hour) {
    final display = hour % 12 == 0 ? 12 : hour % 12;
    return Positioned(
      top: (hour - _firstHour) * _hourHeight,
      left: 0,
      right: 0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: timeWidth,
            child: Text(
              '$display ${hour % 24 >= 12 ? 'PM' : 'AM'}',
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(child: Container(height: 1, color: scheme.outlineVariant)),
        ],
      ),
    );
  }

  Iterable<Widget> _dayCards(BuildContext context, int column, int day) {
    final dayItems = items.where((e) => e.repeatDays.contains(day)).toList();
    return assignLanes(dayItems).entries.map((entry) {
      final item = entry.key;
      final lane = entry.value;
      final width = (dayWidth - 4) / lane.count;
      final top = _top(minutesOf(item.time));
      final height = _top(minutesOf(item.endTime)) - top;
      return Positioned(
        left: timeWidth + column * dayWidth + 2 + lane.index * width,
        top: top + 2,
        width: width - (lane.count > 1 ? 1 : 0),
        height: height < 20 ? 18 : height - 3,
        child: _ClassBlock(
          item: item,
          candy: _colors[subjectKeyForScheduleItem(item)]!,
          compact: compact,
          narrow: width < 30,
          onTap: onTap == null ? null : () => onTap!(item),
        ),
      );
    });
  }

  List<Widget> _nowLine(ColorScheme scheme, List<int> days) {
    final minutes = now!.hour * 60 + now!.minute;
    if (minutes < _firstHour * 60 || minutes > _lastHour * 60) return const [];
    final top = _top(minutes);
    final left = timeWidth + days.indexOf(now!.weekday) * dayWidth;
    return [
      Positioned(
        left: left,
        top: top - 1,
        width: dayWidth,
        height: 2,
        child: IgnorePointer(child: ColoredBox(color: scheme.error)),
      ),
      Positioned(
        left: left - 4,
        top: top - 4,
        width: 8,
        height: 8,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.error,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    ];
  }
}

class _ClassBlock extends StatelessWidget {
  const _ClassBlock({
    required this.item,
    required this.candy,
    required this.compact,
    required this.narrow,
    required this.onTap,
  });

  final ScheduleItem item;
  final Candy candy;
  final bool compact;

  /// Too narrow for horizontal text, so the course code runs downwards.
  final bool narrow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = candy.ink;
    final subject = subjectOf(item);
    return Semantics(
      button: onTap != null,
      label:
          '$subject, ${formatTimeOfDay(item.time)} to '
          '${formatTimeOfDay(item.endTime)}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: candy.block,
        borderRadius: BorderRadius.circular(compact ? 10 : 14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(compact ? 3 : 8),
            // The block height is set by the class length, so text that does
            // not fit is clipped instead of overflowing.
            child: ClipRect(
              child: OverflowBox(
                maxHeight: double.infinity,
                alignment: compact ? Alignment.center : Alignment.topLeft,
                child: compact ? _code(subject, ink) : _details(subject, ink),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Course code split over two lines ("CSCI" / "4311") to fit a phone.
  Widget _code(String subject, Color ink) {
    final style = TextStyle(
      fontSize: 11,
      height: 1.15,
      fontWeight: FontWeight.w800,
      color: ink,
    );
    final code = item.courseCode?.trim() ?? '';
    if (narrow) {
      return RotatedBox(
        quarterTurns: 1,
        child: Text(
          code.isEmpty ? subject : code,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: style,
        ),
      );
    }
    if (code.isEmpty) {
      return Text(
        subject,
        maxLines: 3,
        textAlign: TextAlign.center,
        textScaler: TextScaler.noScaling,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    final match = RegExp(r'^([A-Za-z]+)\s*(\d.*)$').firstMatch(code);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        match == null ? code : '${match[1]}\n${match[2]}',
        textAlign: TextAlign.center,
        textScaler: TextScaler.noScaling,
        style: style,
      ),
    );
  }

  Widget _details(String subject, Color ink) {
    final small = TextStyle(
      fontSize: 11,
      height: 1.3,
      fontWeight: FontWeight.w600,
      color: ink,
    );
    final lecturer = item.lecturer?.trim() ?? '';
    final venue = item.venue?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          subject,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textScaler: TextScaler.noScaling,
          style: small.copyWith(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        for (final line in [
          '${formatTimeOfDay(item.time)} – ${formatTimeOfDay(item.endTime)}',
          venue.isEmpty ? 'No venue yet' : venue,
          if (lecturer.isNotEmpty) lecturer,
        ])
          Text(
            line,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textScaler: TextScaler.noScaling,
            style: small,
          ),
      ],
    );
  }
}
