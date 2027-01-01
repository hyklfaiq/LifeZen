import 'dart:async';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/backup_service.dart';
import '../services/imaluum/imaluum_exams.dart';
import '../services/imaluum/imaluum_timetable.dart';
import '../services/reminder_service.dart';
import '../storage/app_storage.dart';

/// Owns all app data. Every change updates the UI first, then saves, then
/// updates reminders.
class AppController extends ChangeNotifier {
  AppController({
    this.reminders = const ReminderService(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ReminderService reminders;
  final DateTime Function() _clock;

  List<Task> tasks = [];
  List<Exam> exams = [];
  List<ScheduleItem> schedule = [];
  List<Habit> habits = [];
  List<SleepRecord> sleepRecords = [];
  List<Expense> expenses = [];
  List<SavingsGoal> savingsGoals = [];

  /// Budgets keyed 'yyyy-MM'. A missing month has no budget.
  Map<String, double> monthlyBudgets = {};

  /// Monthly spending limits keyed by category.
  Map<String, double> categoryBudgets = {};

  int sleepGoalHours = 8;
  int firstDayOfWeek = DateTime.monday;
  bool scheduleZoom = false;
  ThemeMode themeMode = ThemeMode.light;
  bool isLoaded = false;

  DateTime get now => _clock();

  int _lastId = 0;

  /// Time-based id that stays unique for items created in the same instant.
  int _newId() {
    final id = DateTime.now().microsecondsSinceEpoch;
    return _lastId = id > _lastId ? id : _lastId + 1;
  }

  Future<void> load() async {
    themeMode =
        ThemeMode.values.asNameMap()[await AppStorage.loadTheme()] ??
        ThemeMode.light;
    tasks = await AppStorage.loadList(AppStorage.tasks, Task.fromMap);
    exams = await AppStorage.loadList(AppStorage.exams, Exam.fromMap);
    schedule = await AppStorage.loadList(
      AppStorage.schedule,
      ScheduleItem.fromMap,
    );
    habits = await AppStorage.loadList(AppStorage.habits, Habit.fromMap);
    sleepRecords = await AppStorage.loadList(
      AppStorage.sleepRecords,
      SleepRecord.fromMap,
    );
    expenses = await AppStorage.loadList(AppStorage.expenses, Expense.fromMap);
    savingsGoals = await AppStorage.loadList(
      AppStorage.savingsGoals,
      SavingsGoal.fromMap,
    );
    monthlyBudgets = await AppStorage.loadAmounts(AppStorage.monthlyBudgets);
    categoryBudgets = await AppStorage.loadAmounts(AppStorage.categoryBudgets);
    sleepGoalHours = await AppStorage.loadSleepGoal();
    firstDayOfWeek = await AppStorage.loadFirstDayOfWeek();
    scheduleZoom = await AppStorage.loadScheduleZoom();
    _sort();
    isLoaded = true;
    notifyListeners();
  }

  Future<void> refreshReminders() =>
      reminders.refreshAll(tasks: tasks, schedule: schedule, exams: exams);

  void _sort() {
    exams.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    sleepRecords.sort((a, b) => b.wakeTime.compareTo(a.wakeTime));
    expenses.sort((a, b) => b.date.compareTo(a.date));
  }

  // --------------------------------------------------------------- Saving

  Future<void> _saveTasks() {
    notifyListeners();
    return AppStorage.saveList(AppStorage.tasks, tasks.map((e) => e.toMap()));
  }

  Future<void> _saveExams() {
    _sort();
    notifyListeners();
    return AppStorage.saveList(AppStorage.exams, exams.map((e) => e.toMap()));
  }

  Future<void> _saveSchedule() {
    notifyListeners();
    return AppStorage.saveList(
      AppStorage.schedule,
      schedule.map((e) => e.toMap()),
    );
  }

  Future<void> _saveHabits() {
    notifyListeners();
    return AppStorage.saveList(AppStorage.habits, habits.map((e) => e.toMap()));
  }

  Future<void> _saveSleep() {
    _sort();
    notifyListeners();
    return AppStorage.saveList(
      AppStorage.sleepRecords,
      sleepRecords.map((e) => e.toMap()),
    );
  }

  Future<void> _saveExpenses() {
    _sort();
    notifyListeners();
    return AppStorage.saveList(
      AppStorage.expenses,
      expenses.map((e) => e.toMap()),
    );
  }

  Future<void> _saveSavings() {
    notifyListeners();
    return AppStorage.saveList(
      AppStorage.savingsGoals,
      savingsGoals.map((e) => e.toMap()),
    );
  }

  /// Replaces the item with the same id, or adds it when there is none.
  static void _put<T>(List<T> list, T item, Object Function(T) idOf) {
    final index = list.indexWhere((e) => idOf(e) == idOf(item));
    if (index == -1) {
      list.add(item);
    } else {
      list[index] = item;
    }
  }

  // ---------------------------------------------------------------- Tasks

  /// Adds [task] when its id is 0, otherwise replaces the saved one.
  Future<void> saveTask(Task task) async {
    final saved = task.id == 0
        ? Task.fromMap({...task.toMap(), 'id': _newId()})
        : task;
    _put(tasks, saved, (t) => t.id);
    await _saveTasks();
    await reminders.syncTask(saved);
  }

  Future<void> toggleTask(int id) async {
    final task = tasks.where((t) => t.id == id).firstOrNull;
    if (task == null) return;
    task.completed = !task.completed;

    final next = tasks
        .where((t) => task.nextTaskId != null && t.id == task.nextTaskId)
        .firstOrNull;
    Task? created;
    Task? removed;
    if (task.completed) {
      if (next == null) {
        created = task.nextOccurrence(id: _newId(), now: now);
        task.nextTaskId = created?.id;
        if (created != null) tasks.add(created);
      }
    } else if (next != null && !next.completed) {
      // Undoing a repeating task also takes back the copy it created.
      tasks.remove(next);
      task.nextTaskId = null;
      removed = next;
    }

    await _saveTasks();
    await reminders.syncTask(task);
    if (created != null) await reminders.syncTask(created);
    if (removed != null) await reminders.cancelTask(removed.id);
  }

  Future<void> toggleSubtask(Task task, int index) async {
    task.subtasks[index].done = !task.subtasks[index].done;
    await _saveTasks();
  }

  Future<void> deleteTask(int id) async {
    tasks.removeWhere((t) => t.id == id);
    await _saveTasks();
    await reminders.cancelTask(id);
  }

  // ---------------------------------------------------------------- Exams

  Future<void> saveExam(Exam exam) async {
    final saved = exam.id == 0
        ? Exam.fromMap({...exam.toMap(), 'id': _newId()})
        : exam;
    _put(exams, saved, (e) => e.id);
    await _saveExams();
    await reminders.syncExam(saved);
  }

  Future<void> deleteExam(int id) async {
    exams.removeWhere((e) => e.id == id);
    await _saveExams();
    await reminders.cancelExam(id);
  }

  /// Adds exams that were not imported before, and updates the ones that
  /// i-Ma'luum has changed since.
  Future<({int added, int updated})> importExams(
    List<ImaluumExam> incoming,
  ) async {
    final result = mergeImportedExams(exams, incoming, now: now, newId: _newId);
    final changed = [...result.added, ...result.updated];
    if (changed.isNotEmpty) {
      await _saveExams();
      for (final exam in changed) {
        await reminders.syncExam(exam);
      }
    }
    return (added: result.added.length, updated: result.updated.length);
  }

  // ------------------------------------------------------------- Schedule

  Future<void> saveScheduleItem(ScheduleItem item) async {
    final old = schedule.where((e) => e.id == item.id).firstOrNull;
    final saved = item.id == 0
        ? ScheduleItem.fromMap({...item.toMap(), 'id': _newId()})
        : item;
    _put(schedule, saved, (e) => e.id);
    await _saveSchedule();
    if (old != null) await reminders.cancelClass(old);
    await reminders.addClass(saved);
  }

  Future<void> deleteScheduleItem(int id) async {
    final item = schedule.where((e) => e.id == id).firstOrNull;
    if (item == null) return;
    schedule.remove(item);
    await _saveSchedule();
    await reminders.cancelClass(item);
  }

  Future<void> clearSchedule() async {
    final removed = schedule;
    schedule = [];
    await _saveSchedule();
    for (final item in removed) {
      await reminders.cancelClass(item);
    }
  }

  /// Adds meetings that were not imported before. Returns how many.
  Future<int> importMeetings(List<ImaluumMeeting> meetings) async {
    final known = schedule.map((e) => e.importKey).whereType<String>();
    final added = [
      for (final meeting in excludeImportedMeetings(meetings, known))
        _fromMeeting(meeting),
    ];
    if (added.isEmpty) return 0;

    schedule.addAll(added);
    await _saveSchedule();
    for (final item in added) {
      await reminders.addClass(item);
    }
    return added.length;
  }

  ScheduleItem _fromMeeting(ImaluumMeeting meeting) {
    final start = meeting.start ?? const TimeOfDay(hour: 9, minute: 0);
    return ScheduleItem(
      id: _newId(),
      title: meeting.courseName,
      time: start,
      endTime:
          meeting.end ??
          TimeOfDay(
            hour: start.hour < 23 ? start.hour + 1 : 23,
            minute: start.minute,
          ),
      repeatDays: meeting.hasTime ? [meeting.day!] : [],
      hasTime: meeting.hasTime,
      importKey: meeting.importKey,
      courseCode: meeting.courseCode,
      courseName: meeting.courseName,
      venue: meeting.venue,
      lecturer: meeting.lecturer,
      section: meeting.section,
      semester: meeting.semester,
    );
  }

  // --------------------------------------------------------------- Habits

  Future<void> saveHabit(Habit habit) async {
    final saved = habit.id == 0
        ? Habit.fromMap({...habit.toMap(), 'id': _newId()})
        : habit;
    _put(habits, saved, (h) => h.id);
    await _saveHabits();
  }

  Future<void> toggleHabit(Habit habit, DateTime day) async {
    habit.toggle(day);
    await _saveHabits();
  }

  Future<void> deleteHabit(int id) async {
    habits.removeWhere((h) => h.id == id);
    await _saveHabits();
  }

  // ---------------------------------------------------------------- Sleep

  Future<void> saveSleep(SleepRecord record) async {
    final saved = record.id == 0
        ? SleepRecord.fromMap({...record.toMap(), 'id': _newId()})
        : record;
    _put(sleepRecords, saved, (r) => r.id);
    await _saveSleep();
  }

  Future<void> deleteSleep(int id) async {
    sleepRecords.removeWhere((r) => r.id == id);
    await _saveSleep();
  }

  Future<void> setSleepGoal(int hours) async {
    sleepGoalHours = hours;
    notifyListeners();
    await AppStorage.saveSleepGoal(hours);
  }

  // ---------------------------------------------------------------- Money

  Future<void> saveExpense(Expense expense) async {
    final saved = expense.id == 0
        ? Expense.fromMap({...expense.toMap(), 'id': _newId()})
        : expense;
    _put(expenses, saved, (e) => e.id);
    await _saveExpenses();
  }

  Future<void> deleteExpense(int id) async {
    expenses.removeWhere((e) => e.id == id);
    await _saveExpenses();
  }

  /// A null or zero [amount] removes the budget.
  Future<void> setMonthlyBudget(String monthKey, double? amount) {
    _setAmount(monthlyBudgets, monthKey, amount);
    return AppStorage.saveAmounts(AppStorage.monthlyBudgets, monthlyBudgets);
  }

  Future<void> setCategoryBudget(String category, double? amount) {
    _setAmount(categoryBudgets, category, amount);
    return AppStorage.saveAmounts(AppStorage.categoryBudgets, categoryBudgets);
  }

  void _setAmount(Map<String, double> map, String key, double? amount) {
    if (amount == null || amount <= 0) {
      map.remove(key);
    } else {
      map[key] = amount;
    }
    notifyListeners();
  }

  Future<void> saveSavingsGoal(SavingsGoal goal) async {
    if (goal.id.isEmpty) goal.id = _newId().toString();
    if (goal.currentAmount > goal.targetAmount) {
      goal.currentAmount = goal.targetAmount;
    }
    _put(savingsGoals, goal, (g) => g.id);
    await _saveSavings();
  }

  /// Adds up to the goal's target and returns the amount actually added.
  /// Only that amount is recorded as a Transfer expense.
  Future<double> addSavings(
    SavingsGoal goal,
    double amount, {
    bool countAsSpending = true,
  }) async {
    final room = goal.targetAmount - goal.currentAmount;
    final added = amount.clamp(0.0, room < 0 ? 0.0 : room).toDouble();
    if (added <= 0) return 0;
    goal.currentAmount += added;
    await _saveSavings();
    if (countAsSpending) {
      await saveExpense(
        Expense(
          id: 0,
          title: 'Transfer to ${goal.name}',
          amount: added,
          category: 'Transfer',
          date: now,
        ),
      );
    }
    return added;
  }

  Future<void> removeSavings(SavingsGoal goal, double amount) async {
    final left = goal.currentAmount - amount;
    goal.currentAmount = left < 0 ? 0 : left;
    await _saveSavings();
  }

  Future<void> deleteSavingsGoal(String id) async {
    savingsGoals.removeWhere((g) => g.id == id);
    await _saveSavings();
  }

  // ------------------------------------------------------------- Settings

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await AppStorage.saveTheme(mode.name);
  }

  Future<void> setFirstDayOfWeek(int day) async {
    firstDayOfWeek = day;
    notifyListeners();
    await AppStorage.saveFirstDayOfWeek(day);
  }

  Future<void> setScheduleZoom(bool zoom) async {
    scheduleZoom = zoom;
    notifyListeners();
    await AppStorage.saveScheduleZoom(zoom);
  }

  // --------------------------------------------------------------- Backup

  BackupData createBackup() => BackupData(
    tasks: tasks,
    exams: exams,
    schedule: schedule,
    habits: habits,
    sleepRecords: sleepRecords,
    expenses: expenses,
    savingsGoals: savingsGoals,
    monthlyBudgets: monthlyBudgets,
    categoryBudgets: categoryBudgets,
    sleepGoalHours: sleepGoalHours,
    firstDayOfWeek: firstDayOfWeek,
  );

  /// Replaces everything with the contents of [backup].
  Future<void> restoreBackup(BackupData backup) async {
    tasks = backup.tasks;
    exams = backup.exams;
    schedule = backup.schedule;
    habits = backup.habits;
    sleepRecords = backup.sleepRecords;
    expenses = backup.expenses;
    savingsGoals = backup.savingsGoals;
    monthlyBudgets = backup.monthlyBudgets;
    categoryBudgets = backup.categoryBudgets;
    await _saveTasks();
    await _saveExams();
    await _saveSchedule();
    await _saveHabits();
    await _saveSleep();
    await _saveExpenses();
    await _saveSavings();
    await AppStorage.saveAmounts(AppStorage.monthlyBudgets, monthlyBudgets);
    await AppStorage.saveAmounts(AppStorage.categoryBudgets, categoryBudgets);
    await setSleepGoal(backup.sleepGoalHours);
    await setFirstDayOfWeek(backup.firstDayOfWeek);
    await refreshReminders();
  }
}

/// Gives widgets access to the [AppController] and rebuilds them on change.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
