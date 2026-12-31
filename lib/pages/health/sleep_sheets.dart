import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../widgets/common.dart';

Future<void> editSleep(BuildContext context, {SleepRecord? existing}) async {
  final app = AppScope.of(context);
  final result = await showAppSheet<SleepRecord>(
    context,
    _SleepEditor(existing: existing, goalHours: app.sleepGoalHours),
  );
  if (result != null) await app.saveSleep(result);
}

Future<void> editSleepGoal(BuildContext context) async {
  final app = AppScope.of(context);
  final result = await showAppSheet<int>(
    context,
    _SleepGoalSheet(initial: app.sleepGoalHours),
  );
  if (result != null) await app.setSleepGoal(result);
}

class _SleepEditor extends StatefulWidget {
  const _SleepEditor({this.existing, required this.goalHours});

  final SleepRecord? existing;
  final int goalHours;

  @override
  State<_SleepEditor> createState() => _SleepEditorState();
}

class _SleepEditorState extends State<_SleepEditor> {
  late DateTime _wake = widget.existing?.wakeTime ?? DateTime.now();
  late DateTime _sleep =
      widget.existing?.sleepTime ??
      _wake.subtract(Duration(hours: widget.goalHours));
  late final _note = TextEditingController(text: widget.existing?.note);
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick(DateTime initial, ValueChanged<DateTime> apply) async {
    final picked = await pickDateTime(context, initial);
    if (picked == null || !mounted) return;
    setState(() {
      apply(picked);
      _error = null;
    });
  }

  void _save() {
    final length = _wake.difference(_sleep);
    if (length <= Duration.zero) {
      setState(() => _error = 'Wake time must be after bedtime.');
      return;
    }
    if (length > const Duration(hours: 24)) {
      setState(() => _error = 'That is over 24 hours. Check the dates.');
      return;
    }
    final note = _note.text.trim();
    Navigator.pop(
      context,
      SleepRecord(
        id: widget.existing?.id ?? 0,
        sleepTime: _sleep,
        wakeTime: _wake,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final length = _wake.difference(_sleep);
    return FormSheet(
      title: widget.existing == null ? 'Log sleep' : 'Edit sleep',
      error: _error,
      onSave: _save,
      children: [
        PickerTile(
          icon: Icons.bedtime_outlined,
          label: 'Bedtime',
          value: formatDateTime(_sleep),
          onTap: () => _pick(_sleep, (v) => _sleep = v),
        ),
        PickerTile(
          icon: Icons.wb_sunny_outlined,
          label: 'Woke up',
          value: formatDateTime(_wake),
          onTap: () => _pick(_wake, (v) => _wake = v),
        ),
        if (length > Duration.zero)
          Text(
            '${formatDuration(length)} of sleep',
            style: mutedStyle(context, size: 14),
          ),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Note'),
        ),
      ],
    );
  }
}

class _SleepGoalSheet extends StatefulWidget {
  const _SleepGoalSheet({required this.initial});

  final int initial;

  @override
  State<_SleepGoalSheet> createState() => _SleepGoalSheetState();
}

class _SleepGoalSheetState extends State<_SleepGoalSheet> {
  late int _hours = widget.initial;

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: 'Sleep goal',
      onSave: () => Navigator.pop(context, _hours),
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (var hours = 5; hours <= 10; hours++)
              ChoiceChip(
                label: Text('$hours hours'),
                showCheckmark: false,
                selected: hours == _hours,
                onSelected: (_) => setState(() => _hours = hours),
              ),
          ],
        ),
      ],
    );
  }
}
