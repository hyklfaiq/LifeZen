import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_tab.dart';
import '../app/app_theme.dart';
import '../app/candy.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../utils/app_helpers.dart';
import '../utils/budget_calculator.dart';
import '../utils/dates.dart';
import '../utils/schedule_lookup.dart';
import '../widgets/blocks.dart';
import '../widgets/common.dart';
import '../widgets/goal_avatar.dart';
import '../widgets/habit_icons.dart';
import 'home/settings_sheet.dart';
import 'planner/exam_card.dart';
import 'planner/task_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onOpenTab});

  final ValueChanged<AppTab> onOpenTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    // Keeps the class countdown and "today" lists current.
    _clock = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _seeAll(AppTab tab) => TextButton(
    onPressed: () => widget.onOpenTab(tab),
    child: const Text('See all'),
  );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.now;

    final overdue = app.tasks.where((t) => t.isOverdue(now)).toList()
      ..sort((a, b) => a.displayDate!.compareTo(b.displayDate!));
    final today =
        app.tasks.where((t) => t.occursOn(now) && !t.isOverdue(now)).toList()
          ..sort(compareTasks);
    final tasks = [...overdue, ...today];
    final done = tasks.where((t) => t.completed).length;
    final undated = app.tasks.where((t) => t.isFloating && !t.completed).length;
    final habits = app.habits.where((h) => h.isScheduledOn(now)).toList();
    final exams = app.exams
        .where((e) => e.dateTime.isAfter(now))
        .take(3)
        .toList();

    return PageBody(
      title: 'Heyoooo!',
      subtitle:
          '${_greeting(now)}, ${weekdayNames[now.weekday - 1]} '
          '${now.day} ${monthNames[now.month - 1]}',
      art: BlockArt.lotus,
      actions: [
        IconButton(
          onPressed: () => showAppSheet<void>(context, const SettingsSheet()),
          tooltip: 'Settings',
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
      hero: (_) => _ClassNow(
        slot: currentOrNextClass(app.schedule, now),
        hasSchedule: app.schedule.isNotEmpty,
        now: now,
        onTap: () => widget.onOpenTab(AppTab.schedule),
      ),
      children: [
        if (exams.isNotEmpty) ...[
          SectionHeader('Exams', trailing: _seeAll(AppTab.planner)),
          for (final exam in exams)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ExamCard(
                exam: exam,
                now: now,
                onTap: () => widget.onOpenTab(AppTab.planner),
              ),
            ),
        ],

        SectionHeader('Today', trailing: _seeAll(AppTab.planner)),
        if (tasks.isEmpty)
          EmptyState(
            icon: Icons.wb_sunny_outlined,
            message: undated == 0
                ? 'Nothing due today. Enjoy it!'
                : 'Nothing due today. $undated without a date in Planner.',
          )
        else ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Expanded(child: ProgressLine(value: done / tasks.length)),
                const SizedBox(width: 12),
                Text(
                  done == tasks.length
                      ? 'All done!'
                      : '$done of ${tasks.length} done',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
          ),
          for (final task in tasks.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TaskCard(task: task),
            ),
          if (tasks.length > 6)
            TextButton(
              onPressed: () => widget.onOpenTab(AppTab.planner),
              child: Text('${tasks.length - 6} more in Planner'),
            ),
        ],

        if (habits.isNotEmpty) ...[
          SectionHeader('Habits', trailing: _seeAll(AppTab.health)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final habit in habits)
                _HabitChip(
                  habit: habit,
                  done: habit.isDoneOn(now),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    app.toggleHabit(habit, now);
                  },
                ),
            ],
          ),
        ],

        const SizedBox(height: 28),
        _stats(app, now),

        if (app.savingsGoals.isNotEmpty) ...[
          SectionHeader('Savings', trailing: _seeAll(AppTab.money)),
          Theme(
            data: AppTheme.page(Candy.mint, Theme.of(context).brightness),
            child: AppCard(
              onTap: () => widget.onOpenTab(AppTab.money),
              child: Column(
                children: [
                  for (final (i, goal) in app.savingsGoals.take(3).indexed) ...[
                    if (i > 0) const SizedBox(height: 18),
                    _SavingsRow(goal),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _stats(AppController app, DateTime now) {
    final sleep = app.sleepRecords.firstOrNull;
    final month = formatMonthKey(now);
    final spent = monthlySpent(app.expenses, month);
    final budget = app.monthlyBudgets[month];
    final left = budget == null ? null : budget - spent;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Stat(
              candy: Candy.pink,
              icon: Icons.bedtime_rounded,
              label: 'Last sleep',
              value: sleep == null ? '–' : formatDuration(sleep.duration),
              note: sleep == null
                  ? 'Nothing logged'
                  : 'Woke ${midSentence(formatDate(sleep.wakeTime, now: now))}',
              onTap: () => widget.onOpenTab(AppTab.health),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Stat(
              candy: Candy.mint,
              icon: Icons.account_balance_wallet_rounded,
              label: 'Spent this month',
              value: formatMoney(spent),
              note: left == null
                  ? 'No budget set'
                  : left < 0
                  ? '${formatMoney(-left)} over'
                  : '${formatMoney(left)} left',
              onTap: () => widget.onOpenTab(AppTab.money),
            ),
          ),
        ],
      ),
    );
  }
}

/// What is happening right now, inside the colour block.
class _ClassNow extends StatelessWidget {
  const _ClassNow({
    required this.slot,
    required this.hasSchedule,
    required this.now,
    required this.onTap,
  });

  final ClassSlot? slot;
  final bool hasSchedule;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final slot = this.slot;

    Widget detail(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 19, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );

    final List<Widget> children;
    if (slot == null) {
      children = [
        Text(
          hasSchedule ? 'No more classes today' : 'No classes yet',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          hasSchedule
              ? 'The rest of the day is yours.'
              : "Import them from i-Ma'luum, or add your own.",
          style: theme.textTheme.bodyLarge,
        ),
      ];
    } else {
      final item = slot.item;
      final live = slot.isLive(now);
      final code = item.courseCode?.trim() ?? '';
      final venue = item.venue?.trim() ?? '';
      final lecturer = item.lecturer?.trim() ?? '';
      children = [
        DecoratedBox(
          decoration: ShapeDecoration(
            color: scheme.primary,
            shape: const StadiumBorder(),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Text(
              live
                  ? 'Now, ends in ${countdown(slot.end.difference(now))}'
                  : 'Next, in ${countdown(slot.start.difference(now))}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          subjectOf(item),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.headlineSmall,
        ),
        if (code.isNotEmpty) Text(code, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        detail(
          Icons.schedule_rounded,
          '${formatTimeOfDay(item.time)} – ${formatTimeOfDay(item.endTime)}',
        ),
        detail(
          Icons.location_on_rounded,
          venue.isEmpty ? 'No venue yet' : venue,
        ),
        if (lecturer.isNotEmpty) detail(Icons.person_rounded, lecturer),
      ];
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _HabitChip extends StatelessWidget {
  const _HabitChip({
    required this.habit,
    required this.done,
    required this.onTap,
  });

  final Habit habit;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final candy = habitCandy(habit.icon);
    final brightness = theme.brightness;
    return FilterChip(
      avatar: Icon(
        done ? Icons.check_circle_rounded : habitIcon(habit.icon),
        color: done ? candy.ink : candy.mark(brightness),
      ),
      label: Text(habit.name),
      labelStyle: theme.textTheme.titleSmall?.copyWith(
        color: done ? candy.ink : null,
      ),
      padding: const EdgeInsets.all(10),
      showCheckmark: false,
      selected: done,
      selectedColor: candy.block,
      side: BorderSide(
        color: done ? candy.block : candy.mark(brightness),
        width: 2,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.candy,
    required this.icon,
    required this.label,
    required this.value,
    required this.note,
    required this.onTap,
  });

  final Candy candy;
  final IconData icon;
  final String label;
  final String value;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BlockCard(
      candy: candy,
      onTap: onTap,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 30),
          const SizedBox(height: 14),
          Text(label),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 2),
          Text(note),
        ],
      ),
    );
  }
}

class _SavingsRow extends StatelessWidget {
  const _SavingsRow(this.goal);

  final SavingsGoal goal;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GoalAvatar(imagePath: goal.imagePath, radius: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    '${(goal.progress * 100).floor()}%',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ProgressLine(value: goal.progress),
            ],
          ),
        ),
      ],
    );
  }
}
