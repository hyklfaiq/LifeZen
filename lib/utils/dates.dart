// Calendar helpers. Day arithmetic goes through the DateTime constructor so
// it stays correct across daylight-saving changes.

const monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days, d.hour, d.minute);

/// Whole calendar days from [from] to [to], ignoring the time of day.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The seven weekdays (1 = Monday) starting from [firstDay].
List<int> orderedWeekdays(int firstDay) =>
    List.generate(7, (i) => (firstDay - 1 + i) % 7 + 1);

DateTime startOfWeek(DateTime day, int firstDay) =>
    addDays(dayOf(day), -((day.weekday - firstDay + 7) % 7));

String monthLabel(DateTime month) =>
    '${monthNames[month.month - 1]} ${month.year}';
