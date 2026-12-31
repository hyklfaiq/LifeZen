import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/goal_avatar.dart';
import 'amount_sheet.dart';
import 'savings_editor.dart';

class SavingsCard extends StatelessWidget {
  const SavingsCard({super.key, required this.goal});

  final SavingsGoal goal;

  Future<void> _add(BuildContext context) async {
    final app = AppScope.of(context);
    final room = goal.targetAmount - goal.currentAmount;
    final result = await askAmount(
      context,
      title: 'Add to ${goal.name}',
      saveLabel: 'Add',
      optionTitle: 'Count as spending',
      optionSubtitle: "Takes it out of this month's budget as a transfer.",
      max: room,
      maxError: 'Only ${formatMoney(room)} is left to reach this goal.',
    );
    if (result?.amount == null) return;
    await app.addSavings(goal, result!.amount!, countAsSpending: result.option);
  }

  Future<void> _remove(BuildContext context) async {
    final app = AppScope.of(context);
    final result = await askAmount(
      context,
      title: 'Take from ${goal.name}',
      saveLabel: 'Take out',
      max: goal.currentAmount,
      maxError: 'This goal only has ${formatMoney(goal.currentAmount)}.',
    );
    if (result?.amount != null) await app.removeSavings(goal, result!.amount!);
  }

  @override
  Widget build(BuildContext context) {
    final reached = goal.currentAmount >= goal.targetAmount;
    return AppCard(
      onTap: () => editSavingsGoal(context, existing: goal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GoalAvatar(imagePath: goal.imagePath, radius: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${formatMoney(goal.currentAmount)} of '
                      '${formatMoney(goal.targetAmount)}',
                      style: mutedStyle(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                reached ? 'Reached' : '${(goal.progress * 100).floor()}%',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
          const SizedBox(height: 14),
          ProgressLine(value: goal.progress),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: goal.currentAmount <= 0
                      ? null
                      : () => _remove(context),
                  child: const Text('Take out'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: reached ? null : () => _add(context),
                  child: const Text('Add'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
