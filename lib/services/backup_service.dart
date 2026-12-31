import 'dart:convert';

import '../models/models.dart';

/// Everything a backup file contains.
class BackupData {
  const BackupData({
    required this.tasks,
    required this.exams,
    required this.schedule,
    required this.habits,
    required this.sleepRecords,
    required this.expenses,
    required this.savingsGoals,
    required this.monthlyBudgets,
    required this.categoryBudgets,
    required this.sleepGoalHours,
    required this.firstDayOfWeek,
  });

  static const _app = 'LifeZen';
  static const _version = 1;

  final List<Task> tasks;
  final List<Exam> exams;
  final List<ScheduleItem> schedule;
  final List<Habit> habits;
  final List<SleepRecord> sleepRecords;
  final List<Expense> expenses;
  final List<SavingsGoal> savingsGoals;
  final Map<String, double> monthlyBudgets;
  final Map<String, double> categoryBudgets;
  final int sleepGoalHours;
  final int firstDayOfWeek;

  String encode() => jsonEncode({
    'app': _app,
    'version': _version,
    'createdAt': DateTime.now().toIso8601String(),
    'tasks': [for (final e in tasks) e.toMap()],
    'exams': [for (final e in exams) e.toMap()],
    'schedule': [for (final e in schedule) e.toMap()],
    'habits': [for (final e in habits) e.toMap()],
    'sleepRecords': [for (final e in sleepRecords) e.toMap()],
    'expenses': [for (final e in expenses) e.toMap()],
    'savingsGoals': [for (final e in savingsGoals) e.toMap()],
    'monthlyBudgets': monthlyBudgets,
    'categoryBudgets': categoryBudgets,
    'sleepGoalHours': sleepGoalHours,
    'firstDayOfWeek': firstDayOfWeek,
  });

  /// Reads the whole file before returning, so a damaged backup is rejected
  /// up front instead of being half restored.
  factory BackupData.decode(String source) {
    final Object? root;
    try {
      root = jsonDecode(source);
    } on FormatException {
      throw const FormatException('This file is not a LifeZen backup.');
    }
    if (root is! Map<String, dynamic> || root['app'] != _app) {
      throw const FormatException('This file is not a LifeZen backup.');
    }
    final version = root['version'];
    if (version is! int || version > _version) {
      throw const FormatException(
        'This backup was made by a newer version of LifeZen.',
      );
    }

    try {
      final data = root;
      List<T> list<T>(String key, T Function(Map<String, dynamic>) read) => [
        for (final item in data[key] as List)
          read(Map<String, dynamic>.from(item as Map)),
      ];
      Map<String, double> amounts(String key) =>
          (data[key] as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, (v as num).toDouble()),
          );

      return BackupData(
        tasks: list('tasks', Task.fromMap),
        exams: list('exams', Exam.fromMap),
        schedule: list('schedule', ScheduleItem.fromMap),
        habits: list('habits', Habit.fromMap),
        sleepRecords: list('sleepRecords', SleepRecord.fromMap),
        expenses: list('expenses', Expense.fromMap),
        savingsGoals: list('savingsGoals', SavingsGoal.fromMap),
        monthlyBudgets: amounts('monthlyBudgets'),
        categoryBudgets: amounts('categoryBudgets'),
        sleepGoalHours: (data['sleepGoalHours'] as int).clamp(1, 24),
        firstDayOfWeek: (data['firstDayOfWeek'] as int).clamp(1, 7),
      );
    } catch (_) {
      throw const FormatException('This backup file is damaged.');
    }
  }
}
