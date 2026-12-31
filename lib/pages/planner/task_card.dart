import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/candy.dart';
import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../widgets/common.dart';
import 'task_editor.dart';

/// Open tasks first, then by priority, then by time.
int compareTasks(Task a, Task b) {
  if (a.completed != b.completed) return a.completed ? 1 : -1;
  final priority = b.priority.index.compareTo(a.priority.index);
  if (priority != 0) return priority;
  final aTime = a.displayDate, bTime = b.displayDate;
  if (aTime == null || bTime == null) return 0;
  return aTime.compareTo(bTime);
}

class TaskCard extends StatefulWidget {
  const TaskCard({super.key, required this.task});

  final Task task;

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final task = widget.task;
    final overdue = task.isOverdue(app.now);

    final details = [
      if (task.doAt != null) formatDateTime(task.doAt!, now: app.now),
      if (task.dueDate != null)
        '${overdue ? 'Overdue, due' : 'Due'} '
            '${midSentence(formatDate(task.dueDate!, now: app.now))}'
      else if (overdue)
        'Overdue',
      if (task.repeat != TaskRepeat.none) task.repeat.label,
      // High priority is shown with a flag instead.
      if (task.priority == TaskPriority.low ||
          task.priority == TaskPriority.medium)
        '${task.priority.label} priority',
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(8, 8, 6, 8),
      onTap: () => editTask(context, existing: task),
      child: Column(
        children: [
          Row(
            children: [
              Transform.scale(
                scale: 1.25,
                child: Checkbox(
                  value: task.completed,
                  onChanged: (_) {
                    HapticFeedback.selectionClick();
                    app.toggleTask(task.id);
                  },
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          decoration: task.completed
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.completed
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
                        ),
                      ),
                      if (details.isNotEmpty)
                        Text(
                          details.join(' • '),
                          style: mutedStyle(
                            context,
                          ).copyWith(color: overdue ? scheme.error : null),
                        ),
                      if (task.notes != null)
                        Text(
                          task.notes!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: mutedStyle(context),
                        ),
                    ],
                  ),
                ),
              ),
              if (task.priority == TaskPriority.high && !task.completed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.flag_rounded,
                    size: 24,
                    color: Candy.tangerine.mark(Theme.of(context).brightness),
                    semanticLabel: 'High priority',
                  ),
                ),
              if (task.subtasks.isNotEmpty)
                TextButton.icon(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  iconAlignment: IconAlignment.end,
                  icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                  label: Text('${task.doneSubtasks}/${task.subtasks.length}'),
                ),
            ],
          ),
          if (_expanded)
            for (final (i, subtask) in task.subtasks.indexed)
              CheckboxListTile(
                dense: true,
                contentPadding: const EdgeInsets.only(left: 36, right: 12),
                controlAffinity: ListTileControlAffinity.leading,
                value: subtask.done,
                title: Text(
                  subtask.title,
                  style: const TextStyle(fontSize: 14),
                ),
                onChanged: (_) => app.toggleSubtask(task, i),
              ),
        ],
      ),
    );
  }
}
