import 'package:flutter/material.dart';

import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../utils/budget_calculator.dart';
import '../../utils/dates.dart';
import '../../widgets/common.dart';
import 'amount_sheet.dart';

/// Month total against its budget, and what is left to spend each day.
class BudgetSummary extends StatelessWidget {
  const BudgetSummary({super.key, required this.month, required this.spent});

  final DateTime month;
  final double spent;

  Future<void> _edit(BuildContext context) async {
    final app = AppScope.of(context);
    final key = formatMonthKey(month);
    final current = app.monthlyBudgets[key];
    final result = await askAmount(
      context,
      title: 'Budget for ${monthLabel(month)}',
      initial: current,
      removable: current != null,
      daysInMonth: daysInMonth(month),
    );
    if (result != null) await app.setMonthlyBudget(key, result.amount);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final budget = app.monthlyBudgets[formatMonthKey(month)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Spent', style: theme.textTheme.titleMedium)),
            TextButton(
              onPressed: () => _edit(context),
              child: Text(budget == null ? 'Set budget' : 'Edit budget'),
            ),
          ],
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(formatMoney(spent), style: theme.textTheme.displaySmall),
        ),
        if (budget != null) ...[
          const SizedBox(height: 14),
          ProgressLine(
            value: spent / budget,
            color: spent > budget ? scheme.error : null,
          ),
          const SizedBox(height: 10),
          _summary(context, budget),
          const SizedBox(height: 18),
          _figures(context, app.now, budget),
        ],
      ],
    );
  }

  Widget _summary(BuildContext context, double budget) {
    final left = remainingBudget(budget, spent);
    if (left >= 0) {
      return Text(
        '${formatMoney(left)} left of ${formatMoney(budget)}',
        style: Theme.of(context).textTheme.bodyLarge,
      );
    }
    final error = Theme.of(context).colorScheme.error;
    return Row(
      children: [
        Icon(Icons.warning_amber_rounded, size: 22, color: error),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${formatMoney(-left)} over your ${formatMoney(budget)} budget',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: error),
          ),
        ),
      ],
    );
  }

  Widget _figures(BuildContext context, DateTime now, double budget) {
    final days = daysInMonth(month);
    final left = remainingBudget(budget, spent);
    final isCurrent = formatMonthKey(now) == formatMonthKey(month);
    final allowance = isCurrent && left >= 0
        ? remainingDailyAllowance(left, days - now.day + 1)
        : null;

    Widget figure(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: mutedStyle(context, size: 13)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: Theme.of(context).textTheme.titleMedium),
          ),
        ],
      ),
    );

    return Row(
      children: [
        if (allowance != null) ...[
          figure('Left per day', formatMoney(allowance)),
          const SizedBox(width: 12),
        ],
        figure('Daily budget', formatMoney(monthlyToDaily(budget, days))),
        const SizedBox(width: 12),
        figure('Weekly budget', formatMoney(budget / days * 7)),
      ],
    );
  }
}
