import '../utils/dates.dart';

class Habit {
  Habit({
    required this.id,
    required this.name,
    this.icon = 'check',
    List<int>? days,
    Set<String>? completions,
  }) : days = days ?? [1, 2, 3, 4, 5, 6, 7],
       completions = completions ?? {};

  final int id;
  String name;

  /// Key into the icon set in `habit_icons.dart`.
  String icon;

  /// Weekdays (1 = Monday) this habit is meant for.
  List<int> days;

  /// Completed days as `yyyy-MM-dd`.
  final Set<String> completions;

  bool isScheduledOn(DateTime day) => days.contains(day.weekday);
  bool isDoneOn(DateTime day) => completions.contains(dayKey(day));

  void toggle(DateTime day) {
    final key = dayKey(day);
    if (!completions.remove(key)) completions.add(key);
  }

  /// Scheduled days completed in a row. Days off are skipped, and today
  /// does not break the streak until it is over.
  int streak(DateTime now) {
    if (days.isEmpty) return 0;
    var day = dayOf(now);
    if (!isDoneOn(day)) day = addDays(day, -1);

    var count = 0;
    while (true) {
      if (isDoneOn(day)) {
        count++;
      } else if (isScheduledOn(day)) {
        return count;
      }
      day = addDays(day, -1);
    }
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'icon': icon,
    'days': days,
    'completions': completions.toList()..sort(),
  };

  factory Habit.fromMap(Map<String, dynamic> map) => Habit(
    id: map['id'] as int,
    name: map['name'] as String,
    icon: map['icon'] as String? ?? 'check',
    days: map['days'] == null
        ? null
        : [
            for (final day in map['days'] as List)
              if (day is int && day >= 1 && day <= 7) day,
          ],
    completions: Set<String>.from(map['completions'] as List? ?? const []),
  );
}
