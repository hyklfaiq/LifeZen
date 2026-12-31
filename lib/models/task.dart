import '../utils/dates.dart';

enum TaskPriority {
  none('None'),
  low('Low'),
  medium('Medium'),
  high('High');

  const TaskPriority(this.label);
  final String label;
}

enum TaskRepeat {
  none('Never'),
  daily('Every day'),
  weekdays('Weekdays'),
  weekly('Every week'),
  monthly('Every month');

  const TaskRepeat(this.label);
  final String label;
}

class Subtask {
  Subtask({required this.title, this.done = false});

  String title;
  bool done;

  Map<String, dynamic> toMap() => {'title': title, 'done': done};

  factory Subtask.fromMap(Map<String, dynamic> map) => Subtask(
    title: map['title'] as String? ?? '',
    done: map['done'] as bool? ?? false,
  );
}

class Task {
  final int id;
  String title;
  DateTime? dueDate;
  DateTime? doAt;

  /// Minutes before [notifyAt] to remind.
  /// `-1` = no notification, `null` = smart default for this task's type.
  int? reminderMinutes;
  bool completed;

  String? notes;
  TaskPriority priority;
  TaskRepeat repeat;
  List<Subtask> subtasks;

  /// Day of month a monthly task belongs to, so a task due on the 31st
  /// returns to the 31st after passing through a shorter month.
  int? repeatDay;

  /// Id of the occurrence created when this repeating task was completed.
  int? nextTaskId;

  Task({
    required this.id,
    required this.title,
    this.dueDate,
    this.doAt,
    this.reminderMinutes,
    this.completed = false,
    this.notes,
    this.priority = TaskPriority.none,
    this.repeat = TaskRepeat.none,
    List<Subtask>? subtasks,
    this.repeatDay,
    this.nextTaskId,
  }) : subtasks = subtasks ?? [];

  /// - no date at all          → none (-1)
  /// - planned time present    → 10 min before that time
  /// - due date only (all-day) → 9:00 AM on the due date
  static int smartDefaultReminder({DateTime? dueDate, DateTime? doAt}) {
    if (dueDate == null && doAt == null) return -1;
    return doAt != null ? 10 : 0;
  }

  int get effectiveReminderMinutes =>
      reminderMinutes ?? smartDefaultReminder(dueDate: dueDate, doAt: doAt);

  /// 9:00 AM on the due date.
  DateTime? get dueAnchor => dueDate == null
      ? null
      : DateTime(dueDate!.year, dueDate!.month, dueDate!.day, 9);

  /// The moment the main notification is anchored to.
  DateTime? get notifyAt => doAt ?? dueAnchor;

  /// True when neither a due date nor a planned time is set.
  bool get isFloating => dueDate == null && doAt == null;

  DateTime? get displayDate => dueDate ?? doAt;

  int get doneSubtasks => subtasks.where((s) => s.done).length;

  /// Whether the task is planned for, or due on, [day].
  bool occursOn(DateTime day) =>
      (dueDate != null && isSameDay(dueDate!, day)) ||
      (doAt != null && isSameDay(doAt!, day));

  bool isOverdue(DateTime now) {
    final date = displayDate;
    return !completed && date != null && dayOf(date).isBefore(dayOf(now));
  }

  /// The next open copy of a repeating task, or null if it does not repeat.
  /// Skips occurrences that are already in the past.
  Task? nextOccurrence({required int id, required DateTime now}) {
    final base = displayDate;
    if (repeat == TaskRepeat.none || base == null) return null;

    final anchorDay = repeatDay ?? base.day;
    final today = dayOf(now);
    var next = _advance(dayOf(base), anchorDay);
    while (next.isBefore(today)) {
      next = _advance(next, anchorDay);
    }

    final shift = daysBetween(base, next);
    return Task(
      id: id,
      title: title,
      dueDate: dueDate == null ? null : addDays(dueDate!, shift),
      doAt: doAt == null ? null : addDays(doAt!, shift),
      reminderMinutes: reminderMinutes,
      notes: notes,
      priority: priority,
      repeat: repeat,
      subtasks: [for (final s in subtasks) Subtask(title: s.title)],
      repeatDay: repeat == TaskRepeat.monthly ? anchorDay : null,
    );
  }

  DateTime _advance(DateTime from, int anchorDay) {
    switch (repeat) {
      case TaskRepeat.none:
      case TaskRepeat.daily:
        return addDays(from, 1);
      case TaskRepeat.weekdays:
        var next = addDays(from, 1);
        while (next.weekday > DateTime.friday) {
          next = addDays(next, 1);
        }
        return next;
      case TaskRepeat.weekly:
        return addDays(from, 7);
      case TaskRepeat.monthly:
        final lastDay = DateTime(from.year, from.month + 2, 0).day;
        return DateTime(
          from.year,
          from.month + 1,
          anchorDay < lastDay ? anchorDay : lastDay,
        );
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      if (dueDate != null) 'dueDate': dueDate!.toIso8601String(),
      if (doAt != null) 'doAt': doAt!.toIso8601String(),
      if (reminderMinutes != null) 'reminderMinutes': reminderMinutes,
      'completed': completed,
      if (notes != null) 'notes': notes,
      if (priority != TaskPriority.none) 'priority': priority.name,
      if (repeat != TaskRepeat.none) 'repeat': repeat.name,
      if (subtasks.isNotEmpty)
        'subtasks': [for (final s in subtasks) s.toMap()],
      if (repeatDay != null) 'repeatDay': repeatDay,
      if (nextTaskId != null) 'nextTaskId': nextTaskId,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic value) =>
        value is String ? DateTime.tryParse(value) : null;

    int? parseInt(dynamic value) {
      if (value is num) return value.toInt();
      return value == null ? null : int.tryParse(value.toString());
    }

    // Tasks saved by older versions have none of the newer fields.
    return Task(
      id: map['id'] as int,
      title: map['title'] as String? ?? '',
      dueDate: parseDate(map['dueDate']),
      doAt: parseDate(map['doAt']),
      reminderMinutes: parseInt(map['reminderMinutes']),
      completed: map['completed'] as bool? ?? false,
      notes: map['notes'] as String?,
      priority:
          TaskPriority.values.asNameMap()[map['priority']] ?? TaskPriority.none,
      repeat: TaskRepeat.values.asNameMap()[map['repeat']] ?? TaskRepeat.none,
      subtasks: [
        for (final s in map['subtasks'] as List? ?? const [])
          Subtask.fromMap(Map<String, dynamic>.from(s as Map)),
      ],
      repeatDay: parseInt(map['repeatDay']),
      nextTaskId: parseInt(map['nextTaskId']),
    );
  }
}
