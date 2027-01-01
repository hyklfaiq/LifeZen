import 'package:flutter/material.dart';

import '../models/exam.dart';
import 'dates.dart';

/// "Today", "Tomorrow", "Mon 5 Jan", or "Mon 5 Jan 2028" in another year.
String formatDate(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  switch (daysBetween(today, date)) {
    case 0:
      return 'Today';
    case 1:
      return 'Tomorrow';
    case -1:
      return 'Yesterday';
  }
  final text =
      '${weekdayNames[date.weekday - 1].substring(0, 3)} ${date.day} '
      '${monthNames[date.month - 1].substring(0, 3)}';
  return date.year == today.year ? text : '$text ${date.year}';
}

/// Lower-cases a leading "Today", "Tomorrow" or "Yesterday" for use inside a
/// sentence. Weekday names keep their capital.
String midSentence(String date) => date.replaceFirstMapped(
  RegExp('^(Today|Tomorrow|Yesterday)'),
  (m) => m[0]!.toLowerCase(),
);

String formatDateTime(DateTime date, {DateTime? now}) =>
    '${formatDate(date, now: now)}, ${formatTime(date)}';

/// Like [formatDateTime], but "Mon 5 Jan, AM" while the exact time of the
/// exam is unknown.
String formatExamTime(Exam exam, {DateTime? now}) {
  final session = exam.session;
  return session == null
      ? formatDateTime(exam.dateTime, now: now)
      : '${formatDate(exam.dateTime, now: now)}, ${session.label}';
}

String formatTime(DateTime date) =>
    formatTimeOfDay(TimeOfDay.fromDateTime(date));

String formatTimeOfDay(TimeOfDay time) {
  final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${time.period == DayPeriod.am ? 'AM' : 'PM'}';
}

String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours == 0) return '${minutes}m';
  return minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';
}

/// "RM 1,234.50"
String formatMoney(double amount) {
  final parts = amount.abs().toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  return '${amount < 0 ? '-' : ''}RM $whole.${parts[1]}';
}

/// Reads a typed amount. Accepts "12.50", "12,50" and "1,200.00".
double? parseAmount(String text) {
  var value = text.trim();
  if (RegExp(r'^\d{1,3}(,\d{3})+(\.\d*)?$').hasMatch(value)) {
    value = value.replaceAll(',', '');
  } else {
    value = value.replaceAll(',', '.');
  }
  final amount = double.tryParse(value);
  return amount != null && amount.isFinite ? amount : null;
}

/// A null value uses the fallback, a negative value means no reminder.
String formatReminderLabel(int? minutes, {int? fallbackMinutes}) {
  final value = minutes ?? fallbackMinutes;
  if (value == null) return 'Default';
  if (value < 0) return 'None';
  if (value == 0) return 'At time';
  if (value < 60) return '$value min before';
  if (value % 1440 == 0) {
    final days = value ~/ 1440;
    return days == 1 ? '1 day before' : '$days days before';
  }
  if (value % 60 == 0) {
    final hours = value ~/ 60;
    return hours == 1 ? '1 hour before' : '$hours hours before';
  }
  return '${value ~/ 60}h ${value % 60}m before';
}

String sleepQuality(Duration duration) {
  final hours = duration.inMinutes / 60;
  if (hours > 9) return 'Long';
  if (hours >= 7) return 'Good';
  if (hours >= 6) return 'Okay';
  return 'Low';
}

IconData categoryIcon(String category) => switch (category) {
  'Food' => Icons.restaurant_outlined,
  'Transport' => Icons.directions_bus_outlined,
  'Education' => Icons.school_outlined,
  'Entertainment' => Icons.movie_outlined,
  'Shopping' => Icons.shopping_bag_outlined,
  'Utility' => Icons.receipt_long_outlined,
  'Transfer' => Icons.swap_horiz_outlined,
  _ => Icons.more_horiz,
};

Future<DateTime?> pickDate(BuildContext context, DateTime initial) {
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );
}

/// Opens the date picker followed by the time picker.
Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final date = await pickDate(context, initial);
  if (date == null || !context.mounted) return null;

  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (time == null) return null;

  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
