import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../utils/dates.dart';
import '../../widgets/common.dart';
import '../../widgets/reminder_picker.dart';

/// Opens the exam form and saves the result.
Future<void> editExam(
  BuildContext context, {
  Exam? existing,
  DateTime? date,
}) async {
  final app = AppScope.of(context);
  final result = await showAppSheet<Object>(
    context,
    ExamEditor(existing: existing, date: date),
  );
  if (result is Exam) await app.saveExam(result);
  if (result == ExamEditor.delete && existing != null) {
    await app.deleteExam(existing.id);
    if (context.mounted) {
      showUndo(context, 'Exam deleted', () => app.saveExam(existing));
    }
  }
}

class ExamEditor extends StatefulWidget {
  const ExamEditor({super.key, this.existing, this.date});

  static const delete = 'delete';

  final Exam? existing;
  final DateTime? date;

  @override
  State<ExamEditor> createState() => _ExamEditorState();
}

class _ExamEditorState extends State<ExamEditor> {
  late final Exam? _old = widget.existing;
  late final _title = TextEditingController(text: _old?.title);
  late final _venue = TextEditingController(text: _old?.venue);
  late final _notes = TextEditingController(text: _old?.notes);
  late DateTime _when = _old?.dateTime ?? _defaultTime();
  late int _reminder = _old?.reminderMinutes ?? Exam.defaultReminder;
  String? _error;

  DateTime _defaultTime() {
    final day = widget.date ?? addDays(DateTime.now(), 7);
    return DateTime(day.year, day.month, day.day, 9);
  }

  @override
  void dispose() {
    _title.dispose();
    _venue.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickWhen() async {
    final picked = await pickDateTime(context, _when);
    if (picked != null && mounted) setState(() => _when = picked);
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter the exam or subject name.');
      return;
    }
    final venue = _venue.text.trim();
    final notes = _notes.text.trim();
    Navigator.pop(
      context,
      Exam(
        id: _old?.id ?? 0,
        title: title,
        dateTime: _when,
        venue: venue.isEmpty ? null : venue,
        notes: notes.isEmpty ? null : notes,
        reminderMinutes: _reminder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: _old == null ? 'New exam' : 'Edit exam',
      error: _error,
      onSave: _save,
      onDelete: _old == null
          ? null
          : () => Navigator.pop(context, ExamEditor.delete),
      children: [
        TextField(
          controller: _title,
          autofocus: _old == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Exam',
            hintText: 'e.g. Network Security final',
          ),
        ),
        const SizedBox(height: 8),
        PickerTile(
          icon: Icons.event_outlined,
          label: 'Date and time',
          value: formatDateTime(_when),
          onTap: _pickWhen,
        ),
        ReminderPicker(
          value: _reminder,
          allowUseDefault: false,
          onChanged: (v) =>
              setState(() => _reminder = v ?? Exam.defaultReminder),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _venue,
          decoration: const InputDecoration(labelText: 'Venue'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notes,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Notes',
            hintText: 'Topics, what to bring',
          ),
        ),
      ],
    );
  }
}
