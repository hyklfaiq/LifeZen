import '../utils/dates.dart';

class Exam {
  Exam({
    required this.id,
    required this.title,
    required this.dateTime,
    this.venue,
    this.notes,
    this.reminderMinutes = defaultReminder,
  });

  /// One day before.
  static const defaultReminder = 1440;

  final int id;
  String title;
  DateTime dateTime;
  String? venue;
  String? notes;

  /// Minutes before the exam to remind. `-1` = no reminder.
  int reminderMinutes;

  int daysLeft(DateTime now) => daysBetween(now, dateTime);

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'dateTime': dateTime.toIso8601String(),
    if (venue != null) 'venue': venue,
    if (notes != null) 'notes': notes,
    'reminderMinutes': reminderMinutes,
  };

  factory Exam.fromMap(Map<String, dynamic> map) => Exam(
    id: map['id'] as int,
    title: map['title'] as String,
    dateTime: DateTime.parse(map['dateTime'] as String),
    venue: map['venue'] as String?,
    notes: map['notes'] as String?,
    reminderMinutes:
        (map['reminderMinutes'] as num?)?.toInt() ?? defaultReminder,
  );
}
