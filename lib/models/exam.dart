import '../utils/dates.dart';

/// The half of the day an exam falls in, for exams whose clock time is not
/// known. The i-Ma'luum exam page only says "AM" or "PM".
enum ExamSession {
  am('AM', 9, 12),
  pm('PM', 14, 24),
  unknown('time not set', 9, 24);

  const ExamSession(this.label, this.placeholderHour, this.endHour);

  final String label;

  /// Used for sorting and reminders. Never shown as the exam's time.
  final int placeholderHour;

  /// The exam counts as upcoming until this hour.
  final int endHour;
}

class Exam {
  Exam({
    required this.id,
    required this.title,
    required this.dateTime,
    this.session,
    this.venue,
    this.seat,
    this.notes,
    this.reminderMinutes = defaultReminder,
    this.importKey,
  });

  /// One day before.
  static const defaultReminder = 1440;

  final int id;
  String title;
  DateTime dateTime;

  /// Set while the exact time is unknown. The time in [dateTime] is then only
  /// a placeholder.
  ExamSession? session;
  String? venue;
  String? seat;
  String? notes;

  /// Minutes before the exam to remind. `-1` = no reminder.
  int reminderMinutes;

  /// What i-Ma'luum said when this exam was imported. Null for exams added by
  /// hand.
  String? importKey;

  bool isPast(DateTime now) {
    final end = session == null
        ? dateTime
        : DateTime(
            dateTime.year,
            dateTime.month,
            dateTime.day,
            session!.endHour,
          );
    return end.isBefore(now);
  }

  int daysLeft(DateTime now) => daysBetween(now, dateTime);

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'dateTime': dateTime.toIso8601String(),
    if (session != null) 'session': session!.name,
    if (venue != null) 'venue': venue,
    if (seat != null) 'seat': seat,
    if (notes != null) 'notes': notes,
    'reminderMinutes': reminderMinutes,
    if (importKey != null) 'importKey': importKey,
  };

  factory Exam.fromMap(Map<String, dynamic> map) => Exam(
    id: map['id'] as int,
    title: map['title'] as String,
    dateTime: DateTime.parse(map['dateTime'] as String),
    session: ExamSession.values.asNameMap()[map['session']],
    venue: map['venue'] as String?,
    seat: map['seat'] as String?,
    notes: map['notes'] as String?,
    reminderMinutes:
        (map['reminderMinutes'] as num?)?.toInt() ?? defaultReminder,
    importKey: map['importKey'] as String?,
  );
}
