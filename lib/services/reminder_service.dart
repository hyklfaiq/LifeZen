import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../notification_service.dart';
import '../utils/app_helpers.dart';

/// The platform calls [ReminderService] needs. Replaced by a fake in tests.
abstract interface class ReminderGateway {
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required DateTime dateTime,
    required int reminderMinutes,
    required String detail,
    required String payload,
  });

  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required int weekday,
    required int hour,
    required int minute,
    required int reminderMinutes,
    required String detail,
    required String payload,
  });

  Future<void> cancel(int id);
  Future<void> cancelAll();
}

class LocalReminderGateway implements ReminderGateway {
  const LocalReminderGateway();

  @override
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required DateTime dateTime,
    required int reminderMinutes,
    required String detail,
    required String payload,
  }) => NotificationService.scheduleTask(
    id: id,
    title: title,
    dateTime: dateTime,
    reminderMinutes: reminderMinutes,
    detail: detail,
    payload: payload,
  );

  @override
  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required int weekday,
    required int hour,
    required int minute,
    required int reminderMinutes,
    required String detail,
    required String payload,
  }) => NotificationService.scheduleWeekly(
    id: id,
    title: title,
    weekday: weekday,
    hour: hour,
    minute: minute,
    reminderMinutes: reminderMinutes,
    detail: detail,
    payload: payload,
  );

  @override
  Future<void> cancel(int id) => NotificationService.cancel(id);

  @override
  Future<void> cancelAll() => NotificationService.cancelAll();
}

/// Decides which notifications each task, class and exam should have.
class ReminderService {
  const ReminderService([this._gateway = const LocalReminderGateway()]);

  final ReminderGateway _gateway;

  // Android notification ids are signed 32-bit, so every range below must
  // stay under 2,147,483,647. Classes use 0 – 9,999,999.
  static int scheduleId(int id, int weekday) => (id % 1000000) * 10 + weekday;
  static int examId(int id) => 1800000000 + id % 100000000;
  static int taskId(int id) => 2000000000 + id % 100000000;
  static int taskDueId(int id) => 2100000000 + id % 40000000;

  Future<void> syncTask(Task task) async {
    await cancelTask(task.id);
    await _addTask(task);
  }

  Future<void> _addTask(Task task) async {
    final when = task.notifyAt;
    final lead = task.effectiveReminderMinutes;
    if (task.completed || when == null || lead < 0) return;

    await _try(
      () => _gateway.scheduleOnce(
        id: taskId(task.id),
        title: task.title,
        dateTime: when,
        reminderMinutes: lead,
        detail: '${task.doAt != null ? 'Planned' : 'Due'} ${_absolute(when)}',
        payload: 'task:${task.id}',
      ),
    );

    // With both dates set the planned time drives the main reminder, so the
    // deadline gets its own.
    final due = task.dueAnchor;
    if (task.doAt != null && due != null) {
      await _try(
        () => _gateway.scheduleOnce(
          id: taskDueId(task.id),
          title: task.title,
          dateTime: due,
          reminderMinutes: task.reminderMinutes ?? 0,
          detail: 'Due ${_absolute(due, time: false)}',
          payload: 'task:${task.id}',
        ),
      );
    }
  }

  Future<void> cancelTask(int id) async {
    await _try(() => _gateway.cancel(taskId(id)));
    await _try(() => _gateway.cancel(taskDueId(id)));
  }

  Future<void> addClass(ScheduleItem item) async {
    final lead = item.reminderMinutes ?? 10;
    if (lead < 0 || !item.hasTime) return;

    final start = 'Starts ${formatTimeOfDay(item.time)}';
    final venue = item.venue?.trim() ?? '';
    for (final day in item.repeatDays) {
      await _try(
        () => _gateway.scheduleWeekly(
          id: scheduleId(item.id, day),
          title: item.title,
          weekday: day,
          hour: item.time.hour,
          minute: item.time.minute,
          reminderMinutes: lead,
          detail: venue.isEmpty ? start : '$start • $venue',
          payload: 'schedule:${item.id}:$day',
        ),
      );
    }
  }

  Future<void> cancelClass(ScheduleItem item) async {
    for (final day in item.repeatDays) {
      await _try(() => _gateway.cancel(scheduleId(item.id, day)));
    }
  }

  Future<void> syncExam(Exam exam) async {
    await cancelExam(exam.id);
    await _addExam(exam);
  }

  Future<void> _addExam(Exam exam) async {
    if (exam.reminderMinutes < 0) return;
    final venue = exam.venue?.trim() ?? '';
    final session = exam.session;
    final when = session == null
        ? _absolute(exam.dateTime)
        : '${_absolute(exam.dateTime, time: false)}, ${session.label}';
    await _try(
      () => _gateway.scheduleOnce(
        id: examId(exam.id),
        title: 'Exam: ${exam.title}',
        dateTime: exam.dateTime,
        reminderMinutes: exam.reminderMinutes,
        detail: venue.isEmpty ? when : '$when • $venue',
        payload: 'exam:${exam.id}',
      ),
    );
  }

  Future<void> cancelExam(int id) => _try(() => _gateway.cancel(examId(id)));

  Future<void> refreshAll({
    required List<Task> tasks,
    required List<ScheduleItem> schedule,
    required List<Exam> exams,
  }) async {
    await _try(_gateway.cancelAll);
    for (final task in [...tasks]) {
      await _addTask(task);
    }
    for (final item in [...schedule]) {
      await addClass(item);
    }
    for (final exam in [...exams]) {
      await _addExam(exam);
    }
  }

  /// Notification text is read later than it is written, so it must never
  /// say "Today" or "Tomorrow".
  String _absolute(DateTime d, {bool time = true}) {
    final date = '${d.day}/${d.month}/${d.year}';
    return time ? '$date, ${formatTime(d)}' : date;
  }

  // A failed reminder must never stop the user's data from being saved.
  Future<void> _try(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Reminder update failed: $e');
    }
  }
}
