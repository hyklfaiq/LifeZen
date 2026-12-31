import 'package:flutter/material.dart';

import '../../app/candy.dart';
import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/habit_icons.dart';

/// Opens the habit form and saves the result.
Future<void> editHabit(BuildContext context, {Habit? existing}) async {
  final app = AppScope.of(context);
  final result = await showAppSheet<Object>(
    context,
    HabitEditor(existing: existing),
  );
  if (result is Habit) await app.saveHabit(result);
  if (result == HabitEditor.delete && existing != null) {
    await app.deleteHabit(existing.id);
    if (context.mounted) {
      showUndo(context, 'Habit deleted', () => app.saveHabit(existing));
    }
  }
}

class HabitEditor extends StatefulWidget {
  const HabitEditor({super.key, this.existing});

  static const delete = 'delete';

  final Habit? existing;

  @override
  State<HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends State<HabitEditor> {
  late final Habit? _old = widget.existing;
  late final _name = TextEditingController(text: _old?.name);
  late String _icon = _old?.icon ?? 'check';
  late List<int> _days = _old?.days ?? [1, 2, 3, 4, 5, 6, 7];
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty || _days.isEmpty) {
      setState(
        () => _error = name.isEmpty
            ? 'Enter a name.'
            : 'Choose at least one day.',
      );
      return;
    }
    Navigator.pop(
      context,
      Habit(
        id: _old?.id ?? 0,
        name: name,
        icon: _icon,
        days: _days,
        completions: _old?.completions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return FormSheet(
      title: _old == null ? 'New habit' : 'Edit habit',
      error: _error,
      onSave: _save,
      onDelete: _old == null
          ? null
          : () => Navigator.pop(context, HabitEditor.delete),
      children: [
        TextField(
          controller: _name,
          autofocus: _old == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Habit',
            hintText: 'e.g. Drink 2 litres of water',
          ),
        ),
        const FieldLabel('Icon'),
        Wrap(
          spacing: 4,
          children: [
            for (final entry in habitIcons.entries)
              IconButton(
                onPressed: () => setState(() => _icon = entry.key),
                isSelected: _icon == entry.key,
                tooltip: entry.key,
                style: IconButton.styleFrom(
                  backgroundColor: _icon == entry.key
                      ? habitCandy(entry.key).block
                      : null,
                  foregroundColor: _icon == entry.key
                      ? habitCandy(entry.key).ink
                      : habitCandy(entry.key).mark(brightness),
                  minimumSize: const Size(52, 52),
                  iconSize: 28,
                ),
                icon: Icon(entry.value),
              ),
          ],
        ),
        const FieldLabel('Days'),
        WeekdayPicker(
          selected: _days,
          onChanged: (days) => setState(() => _days = days),
        ),
      ],
    );
  }
}
