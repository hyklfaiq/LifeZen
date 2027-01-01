import '../../models/exam.dart';
import '../../utils/dates.dart';

/// A final exam read from i-Ma'luum.
class ImaluumExam {
  const ImaluumExam({
    required this.courseCode,
    required this.courseName,
    required this.dateTime,
    this.session,
    this.venue,
    this.seat,
  });

  final String courseCode;
  final String courseName;

  /// When [session] is set, only the date comes from the portal and the time
  /// is a placeholder.
  final DateTime dateTime;
  final ExamSession? session;

  final String? venue;
  final String? seat;

  /// Everything the portal said about this exam. Saved with the exam, so the
  /// next import can tell what changed.
  String get importKey => [
    courseCode.toUpperCase(),
    '${dateTime.toIso8601String()} ${session?.name ?? ''}',
    venue ?? '',
    seat ?? '',
  ].map((part) => part.replaceAll('|', '/')).join('|');
}

/// What the final exam page contained.
class ImaluumExamReading {
  const ImaluumExamReading({
    this.exams = const [],
    this.withoutFinal = const {},
    this.undated = const {},
  });

  final List<ImaluumExam> exams;

  /// Course codes marked "No final".
  final Set<String> withoutFinal;

  /// Course codes whose date is missing or could not be read.
  final Set<String> undated;

  /// Explains the subjects that are not in [exams]. Null when there are none.
  String? get note {
    String subjects(Set<String> codes) =>
        codes.length == 1 ? '1 subject has' : '${codes.length} subjects have';
    final parts = [
      if (withoutFinal.isNotEmpty) '${subjects(withoutFinal)} no final.',
      if (undated.isNotEmpty) '${subjects(undated)} no readable date yet.',
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }

  /// Fills in subjects that this reading lacks from [other].
  ImaluumExamReading orElse(ImaluumExamReading other) {
    final settled = {...exams.map((e) => e.courseCode), ...withoutFinal};
    final all = [
      ...exams,
      ...other.exams.where((e) => !settled.contains(e.courseCode)),
    ];
    final dated = all.map((e) => e.courseCode).toSet();
    final none = {...withoutFinal, ...other.withoutFinal}.difference(dated);
    return ImaluumExamReading(
      exams: all,
      withoutFinal: none,
      undated: {...undated, ...other.undated}.difference({...dated, ...none}),
    );
  }
}

/// Reads the final exam table from its visible text.
/// It does not access portal credentials, cookies, or raw HTML.
class ImaluumExamParser {
  const ImaluumExamParser();

  ImaluumExamReading parseTables(List<Map<String, dynamic>> tables) {
    final exams = <String, ImaluumExam>{};
    final withoutFinal = <String>{};
    final undated = <String>{};

    for (final table in tables) {
      final headers = [
        for (final header in table['headers'] as List? ?? const [])
          _clean(header).toLowerCase(),
      ];
      int column(String name) => headers.indexWhere((h) => h.contains(name));

      final code = column('code');
      final date = column('date');
      if (code < 0 || date < 0) continue;
      final name = column('name');
      final time = column('time');
      final venue = column('venue');
      final seat = column('seat');

      for (final raw in table['rows'] as List? ?? const []) {
        final row = raw as List;
        String? cell(int index) {
          if (index < 0 || index >= row.length) return null;
          final value = _clean(row[index]);
          return value.isEmpty || value == '-' ? null : value;
        }

        // Skips repeated headers and "No data available" rows.
        final courseCode = cell(code);
        if (courseCode == null || !_courseCode.hasMatch(courseCode)) continue;

        final dateText = cell(date) ?? '';
        if (RegExp(r'no\s+final', caseSensitive: false).hasMatch(dateText)) {
          withoutFinal.add(courseCode);
          continue;
        }
        final day = _date(dateText);
        if (day == null) {
          undated.add(courseCode);
          continue;
        }

        final (hour, minute, session) = readExamTime(cell(time) ?? '');
        final exam = ImaluumExam(
          courseCode: courseCode,
          courseName: cell(name) ?? courseCode,
          dateTime: DateTime(day.year, day.month, day.day, hour, minute),
          session: session,
          venue: cell(venue),
          seat: cell(seat),
        );
        exams[exam.importKey] = exam;
      }
    }

    return ImaluumExamReading(
      exams: exams.values.toList(),
      withoutFinal: withoutFinal,
      undated: undated,
    );
  }

  static final _courseCode = RegExp(r'^[A-Za-z]{2,}\s*\d');

  String _clean(Object? value) =>
      '${value ?? ''}'.replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Reads dd/mm/yyyy. Returns null for anything that is not a real date.
  DateTime? _date(String text) {
    final match = RegExp(
      r'^(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})\b',
    ).firstMatch(text);
    if (match == null) return null;
    final day = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final date = DateTime(int.parse(match[3]!), month, day);
    return date.day == day && date.month == month ? date : null;
  }
}

/// The final exam page says only "AM" or "PM". A single clock time such as
/// "9:00 AM" is used as it is, and anything else counts as unknown.
(int, int, ExamSession?) readExamTime(String text) {
  final value = text.toUpperCase().replaceAll(RegExp(r'[\s.]'), '');
  (int, int, ExamSession?) placeholder(ExamSession session) =>
      (session.placeholderHour, 0, session);

  if (value == 'AM') return placeholder(ExamSession.am);
  if (value == 'PM') return placeholder(ExamSession.pm);

  final clock = RegExp(
    r'^(\d{1,2})[.:](\d{2})\s*([AP])?\.?(?:M\.?)?$',
    caseSensitive: false,
  ).firstMatch(text);
  if (clock != null) {
    var hour = int.parse(clock[1]!);
    final minute = int.parse(clock[2]!);
    final half = clock[3]?.toUpperCase();
    if (half == 'P' && hour < 12) hour += 12;
    if (half == 'A' && hour == 12) hour = 0;
    // "2:30" without AM or PM is ambiguous.
    final clear = half != null || hour >= 7;
    if (clear && hour < 24 && minute < 60) return (hour, minute, null);
  }
  return placeholder(ExamSession.unknown);
}

/// Merges [read] into [exams].
///
/// An exam that is unchanged on the portal is left alone. When the portal has
/// moved an exam, only the details that changed there are replaced, so edits
/// made in the app survive. An exact time from the slip is also kept when a
/// later import could only read AM or PM.
({List<Exam> added, List<Exam> updated}) mergeImportedExams(
  List<Exam> exams,
  List<ImaluumExam> read, {
  required DateTime now,
  required int Function() newId,
}) {
  final incoming = [for (final exam in read) _keepExactTime(exam, exams)];
  final known = exams.map((e) => e.importKey).whereType<String>().toSet();
  final incomingKeys = incoming.map((e) => e.importKey).toSet();
  // A past exam is never moved: the same code later means a repeated course.
  final movable = exams
      .where(
        (e) =>
            e.importKey != null &&
            !incomingKeys.contains(e.importKey) &&
            !e.isPast(now),
      )
      .toList();

  final added = <Exam>[];
  final updated = <Exam>[];
  for (final item in incoming) {
    final key = item.importKey;
    if (!known.add(key)) continue;

    final parts = key.split('|');
    final index = movable.indexWhere(
      (e) => e.importKey!.split('|').first == parts.first,
    );
    if (index == -1) {
      final exam = Exam(
        id: newId(),
        title: item.courseName,
        dateTime: item.dateTime,
        session: item.session,
        venue: item.venue,
        seat: item.seat,
        importKey: key,
      );
      exams.add(exam);
      added.add(exam);
      continue;
    }

    final exam = movable.removeAt(index);
    final old = exam.importKey!.split('|');
    if (old[1] != parts[1]) {
      exam.dateTime = item.dateTime;
      exam.session = item.session;
    }
    if (old[2] != parts[2]) exam.venue = item.venue;
    if (old[3] != parts[3]) exam.seat = item.seat;
    exam.importKey = key;
    updated.add(exam);
  }
  return (added: added, updated: updated);
}

/// Gives [exam] the exact time known from an earlier import, when it only says
/// AM or PM and still agrees with that time.
ImaluumExam _keepExactTime(ImaluumExam exam, List<Exam> saved) {
  final session = exam.session;
  if (session == null) return exam;
  for (final key in saved.map((e) => e.importKey).whereType<String>()) {
    final [code, moment, ...] = key.split('|');
    final [time, known] = moment.split(' ');
    if (code != exam.courseCode.toUpperCase() || known.isNotEmpty) continue;

    final exact = DateTime.parse(time);
    final agrees = switch (session) {
      ExamSession.am => exact.hour < 12,
      ExamSession.pm => exact.hour >= 12,
      ExamSession.unknown => true,
    };
    if (isSameDay(exact, exam.dateTime) && agrees) {
      return ImaluumExam(
        courseCode: exam.courseCode,
        courseName: exam.courseName,
        dateTime: exact,
        venue: exam.venue,
        seat: exam.seat,
      );
    }
  }
  return exam;
}
