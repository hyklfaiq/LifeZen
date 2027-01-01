import 'package:flutter_test/flutter_test.dart';
import 'package:lifezen_app/models/models.dart';
import 'package:lifezen_app/services/imaluum/imaluum_exam_slip.dart';
import 'package:lifezen_app/services/imaluum/imaluum_exams.dart';
import 'package:lifezen_app/utils/app_helpers.dart';

// All subjects, dates and seats here are made up.
const _headers = [
  'Subject Code',
  'Subject Name',
  'Subject Section',
  'Date',
  'Time',
  'Venue',
  'Seat',
];

ImaluumExamReading _read(List<List<String>> rows) =>
    const ImaluumExamParser().parseTables([
      {'headers': _headers, 'rows': rows},
    ]);

List<String> _row({
  String code = 'ABCD 1001',
  String date = '05/03/2030',
  String time = 'AM',
  String venue = 'HALL A',
  String seat = '12',
}) => [code, 'SAMPLE SUBJECT', '1', date, time, venue, seat];

/// Same layout as the real slip, where columns are written one by one and each
/// position is relative to the one before.
const _slip = '''
%PDF-1.4
/Author (Oracle Reports)
<</Length 6 0 R>>
stream
BT
28.64 678.80 TD
/F0 6.00 Tf
(ABCD 1004) Tj
0.00 -16.00 TD
(ABCD 1001) Tj
0.00 -16.04 TD
(ABCD 1002) Tj
-1.20 49.96 TD
(Course) Tj
60.32 -17.92 TD
(1) Tj
0.00 -16.00 TD
(2) Tj
0.00 -16.04 TD
(1) Tj
-8.32 50.08 TD
(Sec) Tj
15.44 -18.04 TD
(SAMPLE PROJECT) Tj
0.00 -16.00 TD
(SAMPLE SUBJECT \\(LAB\\)) Tj
0.00 -16.04 TD
(SECOND SAMPLE) Tj
-0.48 50.08 TD
(Title) Tj
172.00 -18.04 TD
(4) Tj
0.00 -16.00 TD
(3) Tj
0.00 -16.04 TD
(3) Tj
-6.68 50.08 TD
(Chr) Tj
13.08 -18.04 TD
(No final) Tj
0.00 -16.00 TD
( Tuesday Mar 5 2030,  9:00 AM) Tj
0.00 -16.04 TD
( Thursday Mar 7 2030,  2:30 PM) Tj
9.52 49.92 TD
(Date) Tj
49.60 0.00 TD
(Time) Tj
85.44 0.00 TD
(Venue [ seat no ]) Tj
-147.44 -61.24 TD
(10) Tj
-38.04 0.00 TD
(Total) Tj
ET
27.44 689.80 m 541.28 689.80 l S
BT
28.00 770.00 TD
(Printed by ) Tj
(0000000) Tj
0.00 -38.52 TD
(Name) Tj
47.16 0.00 TD
(SAMPLE STUDENT) Tj
342.40 -69.60 TD
(HALL A [12]) Tj
0.00 -16.04 TD
(ROOM  3 [4]) Tj
-389.00 -60.00 TD
(REMINDER :) Tj
ET
endstream
''';

final _now = DateTime(2030, 3, 1, 10);

({List<Exam> added, List<Exam> updated}) _merge(
  List<Exam> exams,
  List<List<String>> rows, {
  DateTime? now,
}) {
  var id = exams.length;
  return mergeImportedExams(
    exams,
    _read(rows).exams,
    now: now ?? _now,
    newId: () => ++id,
  );
}

void main() {
  group('reading the table', () {
    test('reads day first dates, venue and seat', () {
      final exam = _read([_row()]).exams.single;
      expect(exam.courseCode, 'ABCD 1001');
      expect(exam.courseName, 'SAMPLE SUBJECT');
      expect(dayKeyOf(exam.dateTime), '2030-3-5');
      expect(exam.session, ExamSession.am);
      expect(exam.venue, 'HALL A');
      expect(exam.seat, '12');
    });

    test('counts subjects without a final or a date', () {
      final reading = _read([
        _row(),
        ['ABCD 1002', 'PROJECT', '1', 'No final', '', '', ''],
        ['ABCD 1003', 'SHORT ROW', '1', 'No final'],
        _row(code: 'ABCD 1004', date: ''),
        _row(code: 'ABCD 1005', date: '31/02/2030'),
      ]);
      expect(reading.exams, hasLength(1));
      expect(reading.withoutFinal, hasLength(2));
      expect(reading.undated, hasLength(2));
      expect(
        reading.note,
        '2 subjects have no final. 2 subjects have no readable date yet.',
      );
    });

    test('ignores headers, messages and other tables', () {
      final reading = _read([
        _headers,
        List.filled(7, 'No data available in table'),
      ]);
      expect(reading.exams, isEmpty);
      expect(reading.note, isNull);
      expect(
        const ImaluumExamParser().parseTables([
          {
            'headers': ['Code', 'Day', 'Time'],
            'rows': [
              ['ABCD 1001', 'MON', '10:00 - 11:20'],
            ],
          },
        ]).exams,
        isEmpty,
      );
    });

    test('uses a clock time only when it is clear', () {
      ImaluumExam at(String time) => _read([_row(time: time)]).exams.single;
      expect(at('p.m.').session, ExamSession.pm);
      expect(at('9:00 AM').session, isNull);
      expect(at('9:00 AM').dateTime.hour, 9);
      expect(at('2.30 PM').dateTime, DateTime(2030, 3, 5, 14, 30));
      for (final unclear in ['', 'TBA', '2:30', '9:00 - 12:00 PM']) {
        expect(at(unclear).session, ExamSession.unknown, reason: unclear);
      }
    });
  });

  group('reading the slip', () {
    test('reads exact times, venues and seats', () {
      final reading = const ImaluumExamSlipParser().parse(_slip);
      expect(
        [
          for (final e in reading.exams)
            [
              e.courseCode,
              e.courseName,
              e.dateTime,
              e.session,
              e.venue,
              e.seat,
            ],
        ],
        [
          [
            'ABCD 1001',
            'SAMPLE SUBJECT (LAB)',
            DateTime(2030, 3, 5, 9),
            null,
            'HALL A',
            '12',
          ],
          [
            'ABCD 1002',
            'SECOND SAMPLE',
            DateTime(2030, 3, 7, 14, 30),
            null,
            'ROOM 3',
            '4',
          ],
        ],
      );
      expect(reading.withoutFinal, {'ABCD 1004'});
      expect(reading.undated, isEmpty);
    });

    test('the exam page fills in what the slip lacks', () {
      final page = _read([_row(), _row(code: 'ABCD 1009')]);
      final both = const ImaluumExamSlipParser().parse(_slip).orElse(page);
      expect(
        [for (final e in both.exams) (e.courseCode, e.session)],
        [
          ('ABCD 1001', null),
          ('ABCD 1002', null),
          ('ABCD 1009', ExamSession.am),
        ],
      );

      final noSlip = const ImaluumExamSlipParser().parse('<html>').orElse(page);
      expect(noSlip.exams, page.exams);
    });
  });

  group('importing', () {
    test('the slip sets the exact time, and losing it changes nothing', () {
      final exams = <Exam>[];
      _merge(exams, [_row()]);
      _merge(exams, [_row(time: '9:30 AM')]);
      expect(exams.single.dateTime, DateTime(2030, 3, 5, 9, 30));
      expect(exams.single.session, isNull);

      expect(_merge(exams, [_row()]).updated, isEmpty);
      expect(exams.single.dateTime, DateTime(2030, 3, 5, 9, 30));

      _merge(exams, [_row(time: 'PM')]);
      expect(exams.single.session, ExamSession.pm);
    });

    test('importing twice adds nothing', () {
      final exams = <Exam>[];
      expect(_merge(exams, [_row()]).added, hasLength(1));
      final again = _merge(exams, [_row()]);
      expect(again.added, isEmpty);
      expect(again.updated, isEmpty);
      expect(exams, hasLength(1));
    });

    test('a new venue keeps the time set by the student', () {
      final exams = <Exam>[];
      _merge(exams, [_row()]);
      exams.single
        ..dateTime = DateTime(2030, 3, 5, 9, 30)
        ..session = null;
      final result = _merge(exams, [_row(venue: 'HALL B')]);
      expect(result.updated, hasLength(1));
      expect(exams.single.venue, 'HALL B');
      expect(exams.single.dateTime, DateTime(2030, 3, 5, 9, 30));
      expect(exams.single.session, isNull);
    });

    test('a moved exam replaces the old date', () {
      final exams = <Exam>[];
      _merge(exams, [_row()]);
      _merge(exams, [_row(date: '08/03/2030', time: 'PM')]);
      expect(dayKeyOf(exams.single.dateTime), '2030-3-8');
      expect(exams.single.session, ExamSession.pm);
    });

    test('a repeated course does not overwrite the past exam', () {
      final exams = <Exam>[];
      _merge(exams, [_row()]);
      _merge(exams, [_row(date: '05/09/2030')], now: DateTime(2030, 8));
      expect(exams, hasLength(2));
    });

    test('two papers for one course are both kept', () {
      final exams = <Exam>[];
      _merge(exams, [_row(), _row(date: '06/03/2030')]);
      expect(exams, hasLength(2));
    });

    test('exams added by hand are left alone', () {
      final exams = [
        Exam(id: 1, title: 'SAMPLE SUBJECT', dateTime: DateTime(2030, 3, 5, 9)),
      ];
      _merge(exams, [_row()]);
      expect(exams, hasLength(2));
      expect(exams.first.importKey, isNull);
    });
  });

  test('an AM exam shows no clock time and stays upcoming until noon', () {
    final exams = <Exam>[];
    _merge(exams, [_row()]);
    final exam = Exam.fromMap(exams.single.toMap());
    expect(formatExamTime(exam, now: _now), 'Tue 5 Mar, AM');
    expect(exam.seat, '12');
    expect(exam.importKey, exams.single.importKey);
    expect(exam.isPast(DateTime(2030, 3, 5, 11)), isFalse);
    expect(exam.isPast(DateTime(2030, 3, 5, 13)), isTrue);
  });

  test('exams saved by older versions still load', () {
    final exam = Exam.fromMap({
      'id': 1,
      'title': 'Old exam',
      'dateTime': '2030-03-05T09:00:00.000',
    });
    expect(exam.session, isNull);
    expect(exam.isPast(DateTime(2030, 3, 5, 9, 1)), isTrue);
  });
}

String dayKeyOf(DateTime d) => '${d.year}-${d.month}-${d.day}';
