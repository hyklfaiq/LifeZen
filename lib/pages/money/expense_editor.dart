import 'package:flutter/material.dart';

import '../../app/candy.dart';
import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../widgets/common.dart';

/// Opens the expense form and saves the result.
Future<void> editExpense(
  BuildContext context, {
  Expense? existing,
  DateTime? date,
}) async {
  final app = AppScope.of(context);
  final result = await showAppSheet<Object>(
    context,
    ExpenseEditor(existing: existing, date: date),
  );
  if (result is Expense) await app.saveExpense(result);
  if (result == ExpenseEditor.delete && existing != null) {
    await app.deleteExpense(existing.id);
    if (context.mounted) {
      showUndo(context, 'Expense deleted', () => app.saveExpense(existing));
    }
  }
}

class ExpenseEditor extends StatefulWidget {
  const ExpenseEditor({super.key, this.existing, this.date});

  static const delete = 'delete';

  final Expense? existing;
  final DateTime? date;

  @override
  State<ExpenseEditor> createState() => _ExpenseEditorState();
}

class _ExpenseEditorState extends State<ExpenseEditor> {
  late final Expense? _old = widget.existing;
  late final _amount = TextEditingController(
    text: _old?.amount.toStringAsFixed(2),
  );
  late final _title = TextEditingController(text: _old?.title);
  late String _category = _old?.category ?? expenseCategories.first;
  late DateTime _date = _old?.date ?? widget.date ?? DateTime.now();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await pickDate(context, _date);
    if (picked != null && mounted) setState(() => _date = picked);
  }

  void _save() {
    final amount = parseAmount(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter an amount above zero.');
      return;
    }
    final title = _title.text.trim();
    Navigator.pop(
      context,
      Expense(
        id: _old?.id ?? 0,
        title: title.isEmpty ? _category : title,
        amount: amount,
        category: _category,
        date: _date,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return FormSheet(
      title: _old == null ? 'New expense' : 'Edit expense',
      error: _error,
      onSave: _save,
      onDelete: _old == null
          ? null
          : () => Navigator.pop(context, ExpenseEditor.delete),
      children: [
        TextField(
          controller: _amount,
          autofocus: _old == null,
          textInputAction: TextInputAction.next,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Amount',
            prefixText: 'RM ',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'What for? (optional)',
            hintText: 'e.g. Lunch',
          ),
          onSubmitted: (_) => _save(),
        ),
        const FieldLabel('Category'),
        Wrap(
          spacing: 8,
          children: [
            for (final category in {...expenseCategories, _category})
              ChoiceChip(
                avatar: Icon(
                  categoryIcon(category),
                  color: category == _category
                      ? categoryCandy(category).ink
                      : categoryCandy(category).mark(brightness),
                ),
                selectedColor: categoryCandy(category).block,
                labelStyle: category == _category
                    ? TextStyle(
                        fontWeight: FontWeight.w800,
                        color: categoryCandy(category).ink,
                      )
                    : null,
                label: Text(category),
                showCheckmark: false,
                selected: category == _category,
                onSelected: (_) => setState(() => _category = category),
              ),
          ],
        ),
        const SizedBox(height: 8),
        PickerTile(
          icon: Icons.event_outlined,
          label: 'Date',
          value: formatDate(_date),
          onTap: _pickDate,
        ),
      ],
    );
  }
}
