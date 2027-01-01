import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../app/candy.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../utils/app_helpers.dart';
import '../utils/dates.dart';
import '../widgets/blocks.dart';
import '../widgets/common.dart';
import 'imaluum_import_page.dart';
import 'planner/exam_card.dart';
import 'planner/exam_editor.dart';
import 'planner/month_calendar.dart';
import 'planner/task_card.dart';
import 'planner/task_editor.dart';

class PlannerPage extends StatefulWidget {
  const PlannerPage({super.key});

  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  /// Day and month chosen by the user. Null follows the current date.
  DateTime? _pickedDay;
  DateTime? _pickedMonth;

  List<Widget> _tasks(AppController app, Iterable<Task> tasks) => [
    for (final task in tasks.toList()..sort(compareTasks))
      SwipeToDelete(
        key: ValueKey(task.id),
        id: task.id,
        label: 'Task',
        onDelete: () => app.deleteTask(task.id),
        onUndo: () => app.saveTask(task),
        child: TaskCard(task: task),
      ),
  ];

  void _importExams(AppController app) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Theme(
          data: AppTheme.page(Candy.lilac, Theme.of(context).brightness),
          child: ImaluumExamImportPage(onImport: app.importExams),
        ),
      ),
    );
  }

  Widget _exam(AppController app, Exam exam) {
    return SwipeToDelete(
      key: ValueKey('exam_${exam.id}'),
      id: 'exam_${exam.id}',
      label: 'Exam',
      onDelete: () => app.deleteExam(exam.id),
      onUndo: () => app.saveExam(exam),
      child: ExamCard(
        exam: exam,
        now: app.now,
        onTap: () => editExam(context, existing: exam),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.now;
    final selected = _pickedDay ?? dayOf(now);
    final month = _pickedMonth ?? DateTime(now.year, now.month);

    final overdue = app.tasks.where(
      (t) => t.isOverdue(now) && !t.occursOn(selected),
    );
    final onDay = app.tasks.where((t) => t.occursOn(selected));
    final undated = app.tasks.where((t) => t.isFloating);
    final dayExams = app.exams.where((e) => isSameDay(e.dateTime, selected));
    final upcoming = app.exams.where(
      (e) => !e.isPast(now) && !isSameDay(e.dateTime, selected),
    );

    return PageBody(
      title: 'Planner',
      art: BlockArt.squares,
      actions: [
        MenuAnchor(
          builder: (_, menu, _) => IconButton(
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            tooltip: 'More options',
            icon: const Icon(Icons.more_vert),
          ),
          menuChildren: [
            MenuItemButton(
              leadingIcon: const Icon(Icons.download_outlined),
              onPressed: () => _importExams(app),
              child: const Text("Import exams from i-Ma'luum"),
            ),
          ],
        ),
        IconButton(
          onPressed: () => editExam(context, date: selected),
          tooltip: 'Add exam',
          icon: const Icon(Icons.school_outlined),
        ),
        IconButton.filled(
          onPressed: () => editTask(context, date: selected),
          tooltip: 'Add task',
          icon: const Icon(Icons.add),
        ),
      ],
      hero: (_) => MonthCalendar(
        month: month,
        selected: selected,
        today: now,
        firstDayOfWeek: app.firstDayOfWeek,
        taskDays: {
          for (final task in app.tasks)
            if (!task.completed) ...[
              if (task.dueDate != null) dayKey(task.dueDate!),
              if (task.doAt != null) dayKey(task.doAt!),
            ],
        },
        examDays: {for (final exam in app.exams) dayKey(exam.dateTime)},
        onMonthChanged: (m) => setState(() => _pickedMonth = m),
        onSelected: (d) => setState(() => _pickedDay = d),
      ),
      children: [
        SectionHeader(
          formatDate(selected, now: now),
          trailing: isSameDay(selected, now)
              ? null
              : TextButton(
                  onPressed: () => setState(() {
                    _pickedDay = null;
                    _pickedMonth = null;
                  }),
                  child: const Text('Go to today'),
                ),
        ),
        for (final exam in dayExams) _exam(app, exam),
        ..._tasks(app, onDay),
        if (onDay.isEmpty && dayExams.isEmpty)
          EmptyState(
            icon: Icons.event_available_outlined,
            message: 'Nothing planned for this day.',
            actionLabel: 'Add a task',
            onAction: () => editTask(context, date: selected),
          ),

        if (overdue.isNotEmpty) ...[
          const SectionHeader('Overdue'),
          ..._tasks(app, overdue),
        ],
        if (undated.isNotEmpty) ...[
          const SectionHeader('No date'),
          ..._tasks(app, undated),
        ],
        if (upcoming.isNotEmpty) ...[
          const SectionHeader('Upcoming exams'),
          for (final exam in upcoming) _exam(app, exam),
        ],
      ],
    );
  }
}
