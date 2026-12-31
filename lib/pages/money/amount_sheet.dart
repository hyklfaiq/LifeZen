import 'package:flutter/material.dart';

import '../../utils/app_helpers.dart';
import '../../widgets/common.dart';

/// What the user entered. A null [amount] means "remove it".
class AmountResult {
  const AmountResult(this.amount, {this.option = false});

  final double? amount;
  final bool option;
}

/// Asks for one amount. Returns null when dismissed.
Future<AmountResult?> askAmount(
  BuildContext context, {
  required String title,
  String saveLabel = 'Save',
  double? initial,
  bool removable = false,
  int? daysInMonth,
  String? optionTitle,
  String? optionSubtitle,
  double? max,
  String? maxError,
}) => showAppSheet<AmountResult>(
  context,
  _AmountSheet(
    title: title,
    saveLabel: saveLabel,
    initial: initial,
    removable: removable,
    daysInMonth: daysInMonth,
    optionTitle: optionTitle,
    optionSubtitle: optionSubtitle,
    max: max,
    maxError: maxError,
  ),
);

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({
    required this.title,
    required this.saveLabel,
    required this.initial,
    required this.removable,
    required this.daysInMonth,
    required this.optionTitle,
    required this.optionSubtitle,
    required this.max,
    required this.maxError,
  });

  final String title;
  final String saveLabel;
  final double? initial;
  final bool removable;

  /// When set, the amount can be typed per day and is converted to a month.
  final int? daysInMonth;
  final String? optionTitle;
  final String? optionSubtitle;
  final double? max;
  final String? maxError;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late final _amount = TextEditingController(
    text: widget.initial?.toStringAsFixed(2),
  );
  bool _perDay = false;
  bool _option = true;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final value = parseAmount(_amount.text);
    if (value == null || value <= 0) {
      setState(() => _error = 'Enter an amount above zero.');
      return;
    }
    if (widget.max != null && value > widget.max! + 0.005) {
      setState(() => _error = widget.maxError);
      return;
    }
    Navigator.pop(
      context,
      AmountResult(
        _perDay ? value * widget.daysInMonth! : value,
        option: widget.optionTitle != null && _option,
      ),
    );
  }

  void _setPerDay(bool perDay) {
    final value = parseAmount(_amount.text);
    final days = widget.daysInMonth!;
    setState(() {
      _perDay = perDay;
      if (value != null) {
        _amount.text = (perDay ? value / days : value * days).toStringAsFixed(
          2,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = parseAmount(_amount.text);
    final days = widget.daysInMonth;
    return FormSheet(
      title: widget.title,
      saveLabel: widget.saveLabel,
      error: _error,
      onSave: _save,
      onDelete: widget.removable
          ? () => Navigator.pop(context, const AmountResult(null))
          : null,
      children: [
        if (days != null) ...[
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Per month')),
              ButtonSegment(value: true, label: Text('Per day')),
            ],
            selected: {_perDay},
            onSelectionChanged: (s) => _setPerDay(s.first),
          ),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _amount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Amount',
            prefixText: 'RM ',
          ),
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _save(),
        ),
        if (days != null && value != null && value > 0) ...[
          const SizedBox(height: 8),
          Text(
            _perDay
                ? '${formatMoney(value * days)} for the $days-day month'
                : '${formatMoney(value / days)} a day',
            style: mutedStyle(context, size: 14),
          ),
        ],
        if (widget.optionTitle != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(widget.optionTitle!),
            subtitle: Text(widget.optionSubtitle!),
            value: _option,
            onChanged: (v) => setState(() => _option = v),
          ),
      ],
    );
  }
}
