import 'package:flutter/material.dart';

import '../models/models.dart';
import 'dates.dart';

int minutesOf(TimeOfDay time) => time.hour * 60 + time.minute;

/// Course name when known, otherwise the class title.
String subjectOf(ScheduleItem item) {
  final name = item.courseName?.trim() ?? '';
  return name.isNotEmpty ? name : item.title.trim();
}

class ClassSlot {
  const ClassSlot(this.item, this.start, this.end);

  final ScheduleItem item;
  final DateTime start;
  final DateTime end;

  bool isLive(DateTime now) => !now.isBefore(start) && now.isBefore(end);
}

/// The class running now, or the next one starting today. When classes
/// overlap, the one that ends first is shown.
ClassSlot? currentOrNextClass(List<ScheduleItem> schedule, DateTime now) {
  DateTime at(TimeOfDay t) =>
      DateTime(now.year, now.month, now.day, t.hour, t.minute);

  final today = [
    for (final item in schedule)
      if (item.hasTime && item.repeatDays.contains(now.weekday))
        ClassSlot(item, at(item.time), at(item.endTime)),
  ];

  final live = today.where((c) => c.isLive(now)).toList()
    ..sort((a, b) => a.end.compareTo(b.end));
  if (live.isNotEmpty) return live.first;

  final upcoming = today.where((c) => c.start.isAfter(now)).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  return upcoming.firstOrNull;
}

/// Position of a class among those it overlaps with on the same day.
class Lane {
  const Lane(this.index, this.count);

  final int index;
  final int count;
}

/// Splits overlapping classes into side-by-side lanes.
Map<ScheduleItem, Lane> assignLanes(List<ScheduleItem> dayItems) {
  final items = [...dayItems]
    ..sort((a, b) => minutesOf(a.time).compareTo(minutesOf(b.time)));
  final result = <ScheduleItem, Lane>{};
  var group = <ScheduleItem, int>{};
  var laneEnds = <int>[];

  void closeGroup() {
    group.forEach((item, i) => result[item] = Lane(i, laneEnds.length));
    group = {};
    laneEnds = [];
  }

  for (final item in items) {
    final start = minutesOf(item.time);
    if (laneEnds.every((end) => end <= start)) closeGroup();
    final free = laneEnds.indexWhere((end) => end <= start);
    if (free == -1) {
      group[item] = laneEnds.length;
      laneEnds.add(minutesOf(item.endTime));
    } else {
      group[item] = free;
      laneEnds[free] = minutesOf(item.endTime);
    }
  }
  closeGroup();
  return result;
}

String countdown(Duration left) {
  // Round up, so "1m" is shown until the moment itself.
  final minutes = (left.inSeconds / 60).ceil();
  if (minutes <= 0) return 'now';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '${m}m';
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

String daysLeftLabel(DateTime now, DateTime date) =>
    switch (daysBetween(now, date)) {
      0 => 'Today',
      1 => 'Tomorrow',
      final days => '$days days',
    };
