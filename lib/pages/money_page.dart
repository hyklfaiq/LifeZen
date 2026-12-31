import 'package:flutter/material.dart';

import '../app/candy.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../utils/app_helpers.dart';
import '../utils/budget_calculator.dart';
import '../utils/dates.dart';
import '../widgets/blocks.dart';
import '../widgets/common.dart';
import 'money/budget_card.dart';
import 'money/category_card.dart';
import 'money/expense_editor.dart';
import 'money/month_picker.dart';
import 'money/savings_card.dart';
import 'money/savings_editor.dart';

class MoneyPage extends StatefulWidget {
  const MoneyPage({super.key});

  @override
  State<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends State<MoneyPage> {
  static const _shortList = 8;

  /// Month chosen by the user. Null follows the current month.
  DateTime? _picked;
  bool _showAll = false;

  void _setMonth(DateTime? month) => setState(() {
    _picked = month;
    _showAll = false;
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.now;
    final month = DateTime((_picked ?? now).year, (_picked ?? now).month);
    final key = formatMonthKey(month);
    final isCurrent = key == formatMonthKey(now);
    // New expenses go into the month being viewed.
    final defaultDate = isCurrent ? now : month;
    final expenses = app.expenses
        .where((e) => formatMonthKey(e.date) == key)
        .toList();
    final shown = _showAll ? expenses : expenses.take(_shortList);

    return PageBody(
      title: 'Money',
      art: BlockArt.coins,
      actions: [
        IconButton.filled(
          onPressed: () => editExpense(context, date: defaultDate),
          tooltip: 'Add expense',
          icon: const Icon(Icons.add),
        ),
      ],
      hero: (blockContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () =>
                    _setMonth(DateTime(month.year, month.month - 1)),
                tooltip: 'Previous month',
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () async {
                    final picked = await showMonthPicker(context, month);
                    if (picked != null && mounted) _setMonth(picked);
                  },
                  child: Text(
                    monthLabel(month),
                    style: Theme.of(blockContext).textTheme.titleLarge,
                  ),
                ),
              ),
              IconButton(
                onPressed: () =>
                    _setMonth(DateTime(month.year, month.month + 1)),
                tooltip: 'Next month',
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          if (!isCurrent)
            Center(
              child: TextButton(
                onPressed: () => _setMonth(null),
                child: const Text('Go to this month'),
              ),
            ),
          const SizedBox(height: 8),
          BudgetSummary(month: month, spent: monthlySpent(app.expenses, key)),
        ],
      ),
      children: [
        const SectionHeader('Categories'),
        CategoryCard(expenses: expenses),

        SectionHeader(
          'Expenses',
          trailing: expenses.isEmpty
              ? null
              : Text(
                  '${expenses.length} '
                  '${expenses.length == 1 ? 'item' : 'items'}',
                  style: mutedStyle(context),
                ),
        ),
        if (expenses.isEmpty)
          EmptyState(
            icon: Icons.receipt_long_outlined,
            message: 'No expenses in ${monthLabel(month)}.',
            actionLabel: 'Add an expense',
            onAction: () => editExpense(context, date: defaultDate),
          ),
        for (final expense in shown) _expense(app, expense),
        if (expenses.length > _shortList)
          TextButton(
            onPressed: () => setState(() => _showAll = !_showAll),
            child: Text(
              _showAll ? 'Show fewer' : 'Show all ${expenses.length}',
            ),
          ),

        SectionHeader(
          'Savings',
          trailing: IconButton(
            onPressed: () => editSavingsGoal(context),
            tooltip: 'Add savings goal',
            icon: const Icon(Icons.add),
          ),
        ),
        if (app.savingsGoals.isEmpty)
          EmptyState(
            icon: Icons.savings_outlined,
            message: 'Save towards something, one step at a time.',
            actionLabel: 'Create a goal',
            onAction: () => editSavingsGoal(context),
          ),
        for (final goal in app.savingsGoals)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SavingsCard(goal: goal),
          ),
      ],
    );
  }

  Widget _expense(AppController app, Expense expense) {
    return SwipeToDelete(
      key: ValueKey('expense_${expense.id}'),
      id: 'expense_${expense.id}',
      label: 'Expense',
      onDelete: () => app.deleteExpense(expense.id),
      onUndo: () => app.saveExpense(expense),
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: () => editExpense(context, existing: expense),
        child: ListTile(
          leading: CandyIcon(
            categoryIcon(expense.category),
            categoryCandy(expense.category),
          ),
          title: Text(expense.title),
          subtitle: Text(
            '${expense.category} • ${formatDate(expense.date, now: app.now)}',
          ),
          trailing: Text(
            formatMoney(expense.amount),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ),
    );
  }
}
