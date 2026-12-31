import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/candy.dart';
import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../utils/dates.dart';
import '../../widgets/blocks.dart';
import '../../widgets/common.dart';
import '../../widgets/habit_icons.dart';
import 'habit_editor.dart';

/// A habit with its last seven days. Tap a day to mark it.
class HabitCard extends StatelessWidget {
  const HabitCard({super.key, required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final streak = habit.streak(app.now);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      onTap: () => editHabit(context, existing: habit),
      child: Column(
        children: [
          Row(
            children: [
              CandyIcon(habitIcon(habit.icon), habitCandy(habit.icon)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      streak == 0
                          ? 'No streak yet'
                          : '$streak ${streak == 1 ? 'day' : 'days'} in a row',
                      style: mutedStyle(context, size: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 6; i >= 0; i--)
                Expanded(
                  child: _HabitDay(
                    habit: habit,
                    day: addDays(dayOf(app.now), -i),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HabitDay extends StatelessWidget {
  const _HabitDay({required this.habit, required this.day});

  final Habit habit;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final candy = habitCandy(habit.icon);
    final done = habit.isDoneOn(day);
    final active = habit.isScheduledOn(day) || done;
    void toggle() {
      HapticFeedback.selectionClick();
      app.toggleHabit(habit, day);
    }

    return Semantics(
      button: active,
      checked: done,
      label: '${habit.name}, ${formatDate(day, now: app.now)}',
      excludeSemantics: true,
      onTap: active ? toggle : null,
      child: InkResponse(
        onTap: active ? toggle : null,
        radius: 28,
        child: SizedBox(
          height: 62,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? candy.block : null,
                  border: done || !active
                      ? null
                      : Border.all(color: scheme.outline, width: 2),
                ),
                child: done
                    ? Icon(Icons.check_rounded, size: 22, color: candy.ink)
                    : active
                    ? null
                    : Icon(
                        Icons.remove,
                        size: 14,
                        color: scheme.outlineVariant,
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                weekdayNames[day.weekday - 1].substring(0, 3),
                textScaler: TextScaler.noScaling,
                style: mutedStyle(context, size: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
