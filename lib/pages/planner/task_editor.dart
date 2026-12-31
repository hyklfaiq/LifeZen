import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/reminder_picker.dart';

/// Opens the task form and saves the result.
Future<void> editTask(
  BuildContext context, {
  Task? existing,
  DateTime? date,
}) async {
  final app = AppScope.of(context);
  final result = await showAppSheet<Object>(
    context,
    TaskEditor(existing: existing, date: date),
  );
  if (result is Task) await app.saveTask(result);
  if (result == TaskEditor.delete && existing != null) {
    await app.deleteTask(existing.id);
    if (context.mounted) {
      showUndo(context, 'Task deleted', () => app.saveTask(existing));
    }
  }
}

class TaskEditor extends StatefulWidget {
  const TaskEditor({super.key, this.existing, this.date});

  static const delete = 'delete';

  final Task? existing;

  /// Due date suggested for a new task.
  final DateTime? date;

  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  late final Task? _old = widget.existing;
  late final _title = TextEditingController(text: _old?.title);
  late final _notes = TextEditingController(text: _old?.notes);
  final _newStep = TextEditingController();

  late DateTime? _dueDate = _old == null ? widget.date : _old.dueDate;
  late DateTime? _doAt = _old?.doAt;
  late int? _reminder = _old?.reminderMinutes;
  late TaskPriority _priority = _old?.priority ?? TaskPriority.none;
  late TaskRepeat _repeat = _old?.repeat ?? TaskRepeat.none;
  late final List<Subtask> _steps = [
    for (final s in _old?.subtasks ?? const <Subtask>[])
      Subtask(title: s.title, done: s.done),
  ];
  String? _error;

  bool get _hasDate => _dueDate != null || _doAt != null;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _newStep.dispose();
    super.dispose();
  }

  Future<void> _pickDue() async {
    final picked = await pickDate(
      context,
      _dueDate ?? widget.date ?? DateTime.now(),
    );
    if (picked != null && mounted) setState(() => _dueDate = picked);
  }

  Future<void> _pickDoAt() async {
    final picked = await pickDateTime(
      context,
      _doAt ?? _dueDate ?? DateTime.now(),
    );
    if (picked != null && mounted) setState(() => _doAt = picked);
  }

  void _addStep() {
    final title = _newStep.text.trim();
    if (title.isEmpty) return;
    setState(() => _steps.add(Subtask(title: title)));
    _newStep.clear();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a task title.');
      return;
    }
    _addStep();
    final notes = _notes.text.trim();
    final sameDates = _old?.dueDate == _dueDate && _old?.doAt == _doAt;
    Navigator.pop(
      context,
      Task(
        id: _old?.id ?? 0,
        title: title,
        dueDate: _dueDate,
        doAt: _doAt,
        reminderMinutes: _reminder,
        completed: _old?.completed ?? false,
        notes: notes.isEmpty ? null : notes,
        priority: _priority,
        repeat: _hasDate ? _repeat : TaskRepeat.none,
        subtasks: _steps,
        repeatDay: sameDates ? _old?.repeatDay : null,
        nextTaskId: _old?.nextTaskId,
      ),
    );
  }

  String _reminderHint() {
    final lead =
        _reminder ?? Task.smartDefaultReminder(dueDate: _dueDate, doAt: _doAt);
    if (lead < 0) return 'No reminder.';
    final due = Task(id: 0, title: '', dueDate: _dueDate).dueAnchor;
    final main = (_doAt ?? due!).subtract(Duration(minutes: lead));
    final now = DateTime.now();
    final times = [
      main,
      if (_doAt != null && due != null)
        due.subtract(Duration(minutes: _reminder ?? 0)),
    ].where((t) => t.isAfter(now)).map((t) => midSentence(formatDateTime(t)));
    if (times.isEmpty) return 'That reminder time has already passed.';
    return 'Reminds you ${times.join(', and ')}.';
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: _old == null ? 'New task' : 'Edit task',
      error: _error,
      onSave: _save,
      onDelete: _old == null
          ? null
          : () => Navigator.pop(context, TaskEditor.delete),
      children: [
        TextField(
          controller: _title,
          autofocus: _old == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Title'),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notes,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Notes'),
        ),
        const SizedBox(height: 8),
        PickerTile(
          icon: Icons.event_outlined,
          label: 'Due date',
          value: _dueDate == null ? 'None' : formatDate(_dueDate!),
          onTap: _pickDue,
          onClear: _dueDate == null
              ? null
              : () => setState(() => _dueDate = null),
        ),
        PickerTile(
          icon: Icons.schedule_outlined,
          label: 'Planned time',
          value: _doAt == null ? 'None' : formatDateTime(_doAt!),
          onTap: _pickDoAt,
          onClear: _doAt == null ? null : () => setState(() => _doAt = null),
        ),
        if (_hasDate) ...[
          ReminderPicker(
            value: _reminder,
            smartDueDate: _dueDate,
            smartDoAt: _doAt,
            onChanged: (v) => setState(() => _reminder = v),
          ),
          Text(_reminderHint(), style: mutedStyle(context)),
          const SizedBox(height: 16),
          DropdownButtonFormField<TaskRepeat>(
            initialValue: _repeat,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Repeat'),
            items: [
              for (final repeat in TaskRepeat.values)
                DropdownMenuItem(value: repeat, child: Text(repeat.label)),
            ],
            onChanged: (v) => setState(() => _repeat = v!),
          ),
        ],
        const FieldLabel('Priority'),
        SegmentedButton<TaskPriority>(
          showSelectedIcon: false,
          segments: [
            for (final p in TaskPriority.values)
              ButtonSegment(
                value: p,
                label: Text(p.label, maxLines: 1, softWrap: false),
              ),
          ],
          selected: {_priority},
          onSelectionChanged: (s) => setState(() => _priority = s.first),
        ),
        const FieldLabel('Steps'),
        for (final (i, step) in _steps.indexed)
          Row(
            children: [
              Checkbox(
                value: step.done,
                onChanged: (v) => setState(() => step.done = v!),
              ),
              Expanded(child: Text(step.title)),
              IconButton(
                onPressed: () => setState(() => _steps.removeAt(i)),
                tooltip: 'Remove step',
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
        TextField(
          controller: _newStep,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Add a step',
            suffixIcon: IconButton(
              onPressed: _addStep,
              tooltip: 'Add step',
              icon: const Icon(Icons.add),
            ),
          ),
          // Keeps the keyboard open for the next step.
          onEditingComplete: _addStep,
        ),
      ],
    );
  }
}
