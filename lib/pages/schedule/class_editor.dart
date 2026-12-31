import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../utils/schedule_lookup.dart';
import '../../widgets/common.dart';
import '../../widgets/reminder_picker.dart';

/// Opens the class form and saves the result.
Future<void> editClass(BuildContext context, {ScheduleItem? existing}) async {
  final app = AppScope.of(context);
  final result = await showAppSheet<Object>(
    context,
    ClassEditor(existing: existing),
  );
  if (result is ScheduleItem) await app.saveScheduleItem(result);
  if (result == ClassEditor.delete && existing != null) {
    await app.deleteScheduleItem(existing.id);
    if (context.mounted) {
      showUndo(context, 'Class deleted', () => app.saveScheduleItem(existing));
    }
  }
}

class ClassEditor extends StatefulWidget {
  const ClassEditor({super.key, this.existing});

  static const delete = 'delete';

  final ScheduleItem? existing;

  @override
  State<ClassEditor> createState() => _ClassEditorState();
}

class _ClassEditorState extends State<ClassEditor> {
  late final ScheduleItem? _old = widget.existing;
  late final _title = TextEditingController(text: _old?.title);
  late final _code = TextEditingController(text: _old?.courseCode);
  late final _name = TextEditingController(text: _old?.courseName);
  late final _lecturer = TextEditingController(text: _old?.lecturer);
  late final _venue = TextEditingController(text: _old?.venue);
  late final _section = TextEditingController(text: _old?.section);
  late final _semester = TextEditingController(text: _old?.semester);

  late TimeOfDay _start = _old?.time ?? const TimeOfDay(hour: 9, minute: 0);
  late TimeOfDay _end = _old?.endTime ?? _hourAfter(_start);
  late List<int> _days = [...?_old?.repeatDays];
  late bool _hasTime = _old?.hasTime ?? true;
  late int _reminder = _old?.reminderMinutes ?? 10;
  late bool _showDetails = _details.any((c) => c.text.trim().isNotEmpty);
  String? _error;

  late final _details = [_code, _name, _lecturer, _venue, _section, _semester];

  static TimeOfDay _hourAfter(TimeOfDay time) => time.hour < 23
      ? TimeOfDay(hour: time.hour + 1, minute: time.minute)
      : const TimeOfDay(hour: 23, minute: 59);

  @override
  void dispose() {
    _title.dispose();
    for (final controller in _details) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickStart() async {
    final picked = await showTimePicker(context: context, initialTime: _start);
    if (picked == null || !mounted) return;
    setState(() {
      _start = picked;
      if (minutesOf(_end) <= minutesOf(_start)) _end = _hourAfter(_start);
    });
  }

  Future<void> _pickEnd() async {
    final picked = await showTimePicker(context: context, initialTime: _end);
    if (picked != null && mounted) setState(() => _end = picked);
  }

  String? _validate() {
    if (_title.text.trim().isEmpty) return 'Enter a name.';
    if (!_hasTime) return null;
    if (_days.isEmpty) return 'Choose at least one day.';
    if (minutesOf(_end) <= minutesOf(_start)) {
      return 'End time must be after start time.';
    }
    return null;
  }

  void _save() {
    final error = _validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    String? text(TextEditingController c) {
      final value = c.text.trim();
      return value.isEmpty ? null : value;
    }

    Navigator.pop(
      context,
      ScheduleItem(
        id: _old?.id ?? 0,
        title: _title.text.trim(),
        time: _start,
        endTime: _end,
        repeatDays: _hasTime ? _days : [],
        hasTime: _hasTime,
        importKey: _old?.importKey,
        courseCode: text(_code),
        courseName: text(_name),
        venue: text(_venue),
        lecturer: text(_lecturer),
        section: text(_section),
        semester: text(_semester),
        reminderMinutes: _reminder,
      ),
    );
  }

  Widget _field(TextEditingController controller, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: _old == null ? 'New class' : 'Edit class',
      error: _error,
      onSave: _save,
      onDelete: _old == null
          ? null
          : () => Navigator.pop(context, ClassEditor.delete),
      children: [
        TextField(
          controller: _title,
          autofocus: _old == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Name',
            hintText: 'e.g. Network Security or Gym',
          ),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Fixed time'),
          subtitle: const Text('Turn off to list it outside the timetable'),
          value: _hasTime,
          onChanged: (v) => setState(() => _hasTime = v),
        ),
        if (_hasTime) ...[
          const FieldLabel('Days'),
          WeekdayPicker(
            selected: _days,
            onChanged: (days) => setState(() => _days = days),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: PickerTile(
                  icon: Icons.schedule_outlined,
                  label: 'Starts',
                  value: formatTimeOfDay(_start),
                  onTap: _pickStart,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PickerTile(
                  icon: Icons.schedule_outlined,
                  label: 'Ends',
                  value: formatTimeOfDay(_end),
                  onTap: _pickEnd,
                ),
              ),
            ],
          ),
          ReminderPicker(
            value: _reminder,
            allowUseDefault: false,
            onChanged: (v) => setState(() => _reminder = v ?? 10),
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Class details'),
          subtitle: const Text('Course, lecturer, venue and section'),
          value: _showDetails,
          onChanged: (v) => setState(() => _showDetails = v),
        ),
        if (_showDetails) ...[
          const SizedBox(height: 8),
          _field(_code, 'Course code'),
          _field(_name, 'Course name'),
          _field(_lecturer, 'Lecturer'),
          _field(_venue, 'Venue'),
          Row(
            children: [
              Expanded(child: _field(_section, 'Section')),
              const SizedBox(width: 12),
              Expanded(child: _field(_semester, 'Semester')),
            ],
          ),
        ],
      ],
    );
  }
}
