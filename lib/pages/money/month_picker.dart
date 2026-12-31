import 'package:flutter/material.dart';

import '../../utils/dates.dart';
import '../../widgets/common.dart';

Future<DateTime?> showMonthPicker(BuildContext context, DateTime initial) =>
    showAppSheet<DateTime>(context, _MonthPicker(initial: initial));

class _MonthPicker extends StatefulWidget {
  const _MonthPicker({required this.initial});

  final DateTime initial;

  @override
  State<_MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<_MonthPicker> {
  late int _year = widget.initial.year;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _year--),
                  tooltip: 'Previous year',
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '$_year',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _year++),
                  tooltip: 'Next year',
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var row = 0; row < 4; row++)
              Row(
                children: [
                  for (var m = row * 3 + 1; m <= row * 3 + 3; m++)
                    Expanded(child: _month(m)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _month(int month) {
    final selected =
        _year == widget.initial.year && month == widget.initial.month;
    void pick() => Navigator.pop(context, DateTime(_year, month));
    final label = Text(monthNames[month - 1].substring(0, 3));
    return Padding(
      padding: const EdgeInsets.all(4),
      child: selected
          ? FilledButton(onPressed: pick, child: label)
          : TextButton(
              onPressed: pick,
              style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
              child: label,
            ),
    );
  }
}
