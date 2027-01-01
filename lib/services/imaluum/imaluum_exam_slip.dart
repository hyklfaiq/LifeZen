import '../../models/exam.dart';
import 'imaluum_exams.dart';

/// Reads the examination slip, the PDF behind the Print button. Unlike the
/// final exam page, it has the exact time of each exam.
///
/// The slip stores its text uncompressed, so it needs no PDF library. It also
/// holds personal details, but only the exam rows are returned.
class ImaluumExamSlipParser {
  const ImaluumExamSlipParser();

  /// Returns an empty reading when [pdf] is not a slip this can read.
  ImaluumExamReading parse(String pdf) {
    final exams = <ImaluumExam>[];
    final withoutFinal = <String>{};
    final undated = <String>{};

    for (final page in pdf.split('endstream')) {
      final pieces = _pieces(page);
      _Piece? heading(String text) => pieces
          .where((p) => p.text.toLowerCase().startsWith(text))
          .firstOrNull;
      final title = heading('title');
      final credit = heading('chr');
      final venue = heading('venue');
      if (title == null || credit == null || venue == null) continue;

      final rows =
          pieces
              .where(
                (p) =>
                    p.x < title.x &&
                    p.y < title.y &&
                    _courseCode.hasMatch(p.text),
              )
              .toList()
            ..sort((a, b) => b.y.compareTo(a.y));
      final end =
          pieces
              .where((p) => p.text == 'Total' && p.y < title.y)
              .firstOrNull
              ?.y ??
          double.negativeInfinity;

      for (var i = 0; i < rows.length; i++) {
        final top = rows[i].y + _slack;
        final bottom = (i + 1 < rows.length ? rows[i + 1].y : end) + _slack;
        // Long text may wrap, so a row runs down to the next one.
        String column(double from, double to) {
          final found =
              pieces
                  .where(
                    (p) =>
                        p.x >= from - _slack &&
                        p.x < to - _slack &&
                        p.y <= top &&
                        p.y > bottom,
                  )
                  .toList()
                ..sort(
                  (a, b) => (a.y - b.y).abs() < _slack
                      ? a.x.compareTo(b.x)
                      : b.y.compareTo(a.y),
                );
          return found.map((p) => p.text).join(' ').trim();
        }

        final code = rows[i].text;
        final when = column(credit.x, venue.x);
        if (when.toLowerCase().contains('no final')) {
          withoutFinal.add(code);
          continue;
        }
        final date = _date(when);
        if (date == null) {
          undated.add(code);
          continue;
        }
        final (place, seat) = _venue(column(venue.x, double.infinity));
        final name = column(title.x, credit.x);
        exams.add(
          ImaluumExam(
            courseCode: code,
            courseName: name.isEmpty ? code : name,
            dateTime: date.$1,
            session: date.$2,
            venue: place,
            seat: seat,
          ),
        );
      }
    }

    return ImaluumExamReading(
      exams: exams,
      withoutFinal: withoutFinal,
      undated: undated,
    );
  }

  /// Tolerance, in points, for text that is not perfectly aligned.
  static const _slack = 4.0;

  static final _courseCode = RegExp(r'^[A-Za-z]{2,}\s*\d{3,}\w*$');

  static const _months = [
    'jan',
    'feb',
    'mar',
    'apr',
    'may',
    'jun',
    'jul',
    'aug',
    'sep',
    'oct',
    'nov',
    'dec',
  ];

  /// Reads "Tuesday Jan 26 2027,  9:00 AM".
  (DateTime, ExamSession?)? _date(String text) {
    final match = RegExp(
      r'([A-Za-z]{3})[a-z]*\s+(\d{1,2})\s*,?\s+(\d{4})\b[\s,]*(.*)',
    ).firstMatch(text);
    if (match == null) return null;
    final month = _months.indexOf(match[1]!.toLowerCase()) + 1;
    final day = int.parse(match[2]!);
    final date = DateTime(int.parse(match[3]!), month, day);
    if (month == 0 || date.day != day) return null;

    final (hour, minute, session) = readExamTime(match[4]!.trim());
    return (DateTime(date.year, month, day, hour, minute), session);
  }

  /// Splits "HALL A [12]" into the venue and the seat.
  (String?, String?) _venue(String text) {
    final match = RegExp(r'^(.*?)\s*\[([^\]]*)\]').firstMatch(text);
    final place = (match?[1] ?? text).trim();
    final seat = (match?[2] ?? '').trim();
    return (place.isEmpty ? null : place, seat.isEmpty ? null : seat);
  }

  /// Every piece of text on a page with its position, where y grows upwards.
  List<_Piece> _pieces(String page) {
    final pieces = <_Piece>[];
    final numbers = <double>[];
    var text = '';
    var x = 0.0;
    var y = 0.0;
    var joined = false;

    for (final token in _token.allMatches(page)) {
      if (token[1] case final string?) {
        text = string.replaceAllMapped(RegExp(r'\\(.)'), (m) => m[1]!);
      } else if (token[2] case final number?) {
        numbers.add(double.parse(number));
      } else {
        final count = numbers.length;
        switch (token[3]) {
          case 'BT':
            x = y = 0;
            joined = false;
          case 'Td' || 'TD' when count >= 2:
            x += numbers[count - 2];
            y += numbers[count - 1];
            joined = false;
          case 'Tm' when count >= 6:
            x = numbers[count - 2];
            y = numbers[count - 1];
            joined = false;
          case 'Tj':
            // Text drawn without moving continues the piece before it.
            final before = joined ? pieces.removeLast().text : '';
            pieces.add(_Piece(x, y, '$before$text'));
            joined = true;
        }
        numbers.clear();
      }
    }
    return [
      for (final piece in pieces)
        _Piece(
          piece.x,
          piece.y,
          piece.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
        ),
    ];
  }

  /// A string, a number, or an operator.
  static final _token = RegExp(
    r'\(((?:[^()\\]|\\.)*)\)|(-?(?:\d+\.?\d*|\.\d+))|([A-Za-z]+)',
    dotAll: true,
  );
}

class _Piece {
  const _Piece(this.x, this.y, this.text);

  final double x;
  final double y;
  final String text;
}
