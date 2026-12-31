import 'package:flutter/material.dart';

import '../utils/app_helpers.dart';

// Shared reminder picker used by tasks and weekly schedules.
//
// Task mode:
// - null uses the smart default.
// - -1 disables the reminder.
// - 0 means the reminder is sent at the scheduled time.
//
// Schedule mode:
// - Uses a fixed reminder value, with 10 minutes as the default.
class ReminderPicker extends StatelessWidget {
  const ReminderPicker({
    super.key,
    required this.value,
    this.smartDueDate,
    this.smartDoAt,
    required this.onChanged,
    this.allowUseDefault = true,
  });

  final int? value;
  final DateTime? smartDueDate;
  final DateTime? smartDoAt;
  final ValueChanged<int?> onChanged;
  final bool allowUseDefault;

  // Common options shown in the reminder picker.
  static const List<int> presets = [0, 10, 30, 60, 1440];

  // Used internally to distinguish special picker options.
  static const int _smartSentinel = -999998;
  static const int _customSentinel = -999999;

  String _smartLabel() {
    if (smartDoAt != null) return '10 min before scheduled time';
    if (smartDueDate != null) return '9:00 AM on due date';

    return 'No notification';
  }

  String _currentLabel() {
    if (value == null) {
      return 'Smart: ${_smartLabel()}';
    }

    if (value! < 0) return 'None';

    return formatReminderLabel(value);
  }

  Future<void> _pickCustom(BuildContext context) async {
    final result = await showDialog<int>(
      context: context,
      builder: (context) => const _CustomReminderDialog(),
    );

    if (result != null) {
      onChanged(result);
    }
  }

  Future<void> _openSheet(BuildContext context) async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final options = <int>[
          if (allowUseDefault) _smartSentinel,
          -1,
          ...presets,
        ];

        // Keep saved custom values available in the picker.
        final isCustom =
            value != null && value! >= 0 && !presets.contains(value);

        final group = value == null
            ? _smartSentinel
            : (value! >= 0 && !presets.contains(value)
                  ? _customSentinel
                  : value);

        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ListTile(
                  title: Text(
                    'Reminder',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                RadioGroup<int>(
                  groupValue: group,
                  onChanged: (v) {
                    Navigator.of(sheetContext).pop(v);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final option in options)
                        RadioListTile<int>(
                          value: option,
                          title: Text(
                            option == _smartSentinel
                                ? 'Smart default'
                                : option == -1
                                ? 'None'
                                : formatReminderLabel(option),
                          ),
                          subtitle: option == _smartSentinel
                              ? Text(
                                  _smartLabel(),
                                  style: TextStyle(
                                    color: Theme.of(
                                      sheetContext,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                )
                              : null,
                        ),
                      if (isCustom)
                        RadioListTile<int>(
                          value: _customSentinel,
                          title: Text(formatReminderLabel(value)),
                          subtitle: const Text('Custom'),
                        ),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.tune),
                  title: const Text('Custom...'),
                  subtitle: const Text('Pick any amount up to 7 days'),
                  onTap: () {
                    Navigator.of(sheetContext).pop(_customSentinel);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );

    if (!context.mounted) return;

    if (selected == _customSentinel) {
      await _pickCustom(context);
    } else if (selected == _smartSentinel) {
      onChanged(null);
    } else if (selected != null) {
      onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.notifications_outlined),
      title: const Text('Reminder'),
      subtitle: Text(_currentLabel()),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _openSheet(context),
    );
  }
}

class _CustomReminderDialog extends StatefulWidget {
  const _CustomReminderDialog();

  @override
  State<_CustomReminderDialog> createState() => _CustomReminderDialogState();
}

class _CustomReminderDialogState extends State<_CustomReminderDialog> {
  final _controller = TextEditingController(text: '15');

  String _unit = 'minutes';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = int.tryParse(_controller.text.trim());

    if (amount == null || amount < 0) return;

    final minutes = switch (_unit) {
      'hours' => amount * 60,
      'days' => amount * 1440,
      _ => amount,
    };

    // Limit custom reminders to 7 days.
    Navigator.of(context).pop(minutes.clamp(0, 10080));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Custom reminder'),
      content: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount'),
              onSubmitted: (_) => _submit(),
            ),
          ),
          const SizedBox(width: 12),
          DropdownButton<String>(
            value: _unit,
            items: const [
              DropdownMenuItem(value: 'minutes', child: Text('min')),
              DropdownMenuItem(value: 'hours', child: Text('hours')),
              DropdownMenuItem(value: 'days', child: Text('days')),
            ],
            onChanged: (v) {
              setState(() => _unit = v ?? 'minutes');
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
