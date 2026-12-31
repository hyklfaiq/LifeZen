import 'package:flutter/material.dart';

import '../../app/candy.dart';
import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../widgets/blocks.dart';
import '../../widgets/common.dart';
import 'amount_sheet.dart';
import 'spending_donut.dart';

/// Donut of the month, then spending per category, largest first. A category with a limit fills
/// towards that limit; the others show their share of the month's spending.
class CategoryCard extends StatelessWidget {
  const CategoryCard({super.key, required this.expenses});

  final List<Expense> expenses;

  Future<void> _editLimit(BuildContext context, String category) async {
    final app = AppScope.of(context);
    final current = app.categoryBudgets[category];
    final result = await askAmount(
      context,
      title: '$category limit per month',
      initial: current,
      removable: current != null,
    );
    if (result != null) await app.setCategoryBudget(category, result.amount);
  }

  Future<void> _chooseCategory(BuildContext context) async {
    final category = await showAppSheet<String>(
      context,
      SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final category in expenseCategories)
              Builder(
                builder: (sheetContext) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  leading: CandyIcon(
                    categoryIcon(category),
                    categoryCandy(category),
                  ),
                  title: Text(category),
                  onTap: () => Navigator.pop(sheetContext, category),
                ),
              ),
          ],
        ),
      ),
    );
    if (category != null && context.mounted) {
      await _editLimit(context, category);
    }
  }

  @override
  Widget build(BuildContext context) {
    final limits = AppScope.of(context).categoryBudgets;
    final totals = {for (final category in limits.keys) category: 0.0};
    var all = 0.0;
    for (final e in expenses) {
      totals.update(e.category, (v) => v + e.amount, ifAbsent: () => e.amount);
      all += e.amount;
    }
    final rows = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
              child: Text(
                'Your spending by category will show here.',
                style: mutedStyle(context, size: 14),
              ),
            ),
          if (all > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: SpendingDonut(
                amounts: [
                  for (final row in rows)
                    if (row.value > 0) (row.key, row.value),
                ],
              ),
            ),
          for (final row in rows)
            _row(context, row.key, row.value, limits[row.key], all),
          TextButton(
            onPressed: () => _chooseCategory(context),
            child: const Text('Set a category limit'),
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String category,
    double spent,
    double? limit,
    double all,
  ) {
    final theme = Theme.of(context);
    final candy = categoryCandy(category);
    final over = limit != null && spent > limit;
    final String note;
    if (limit == null) {
      note = '${(spent / all * 100).round()}% of spending';
    } else if (over) {
      note = '${formatMoney(spent - limit)} over ${formatMoney(limit)}';
    } else {
      note = '${formatMoney(limit - spent)} left of ${formatMoney(limit)}';
    }

    return InkWell(
      onTap: () => _editLimit(context, category),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          children: [
            CandyIcon(categoryIcon(category), candy, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          category,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      Text(
                        formatMoney(spent),
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressLine(
                    value: spent / (limit ?? all),
                    color: over
                        ? theme.colorScheme.error
                        : candy.mark(theme.brightness),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (over) ...[
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(child: Text(note, style: mutedStyle(context))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
