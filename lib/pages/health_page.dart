import 'package:flutter/material.dart';

import '../app/candy.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../utils/app_helpers.dart';
import '../widgets/blocks.dart';
import '../widgets/common.dart';
import 'health/habit_card.dart';
import 'health/habit_editor.dart';
import 'health/sleep_sheets.dart';
import 'health/sleep_week_chart.dart';

class HealthPage extends StatefulWidget {
  const HealthPage({super.key});

  @override
  State<HealthPage> createState() => _HealthPageState();
}

class _HealthPageState extends State<HealthPage> {
  static const _shortList = 7;
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final records = app.sleepRecords;
    final shown = _showAll ? records : records.take(_shortList).toList();

    return PageBody(
      title: 'Health',
      art: BlockArt.lotus,
      actions: [
        IconButton(
          onPressed: () => editHabit(context),
          tooltip: 'Add habit',
          icon: const Icon(Icons.add_task_outlined),
        ),
        IconButton.filled(
          onPressed: () => editSleep(context),
          tooltip: 'Log sleep',
          icon: const Icon(Icons.bedtime_outlined),
        ),
      ],
      hero: (context) => _sleep(context, app),
      children: [
        const SectionHeader('Habits'),
        if (app.habits.isEmpty)
          EmptyState(
            icon: Icons.self_improvement_outlined,
            message: 'Small things you want to do regularly.',
            actionLabel: 'Add a habit',
            onAction: () => editHabit(context),
          ),
        for (final habit in app.habits)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: HabitCard(habit: habit),
          ),

        const SectionHeader('Sleep history'),
        if (records.isEmpty)
          EmptyState(
            icon: Icons.bedtime_outlined,
            message: 'No sleep logged yet.',
            actionLabel: 'Log sleep',
            onAction: () => editSleep(context),
          ),
        for (final record in shown) _record(app, record),
        if (records.length > _shortList)
          TextButton(
            onPressed: () => setState(() => _showAll = !_showAll),
            child: Text(_showAll ? 'Show fewer' : 'Show all ${records.length}'),
          ),
      ],
    );
  }

  /// [context] is the one from the colour block, so it is only used for
  /// styling and not for opening sheets.
  Widget _sleep(BuildContext context, AppController app) {
    final text = Theme.of(context).textTheme;
    final latest = app.sleepRecords.firstOrNull;
    final goal = Duration(hours: app.sleepGoalHours);

    final String note;
    if (latest == null) {
      note = 'Log a night to see how it compares with your goal.';
    } else if (latest.duration >= goal) {
      note = 'You reached your ${app.sleepGoalHours}-hour goal!';
    } else {
      note =
          '${formatDuration(goal - latest.duration)} under your '
          '${app.sleepGoalHours}-hour goal.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Last sleep', style: text.titleMedium)),
            TextButton(
              onPressed: () => editSleepGoal(this.context),
              child: const Text('Edit goal'),
            ),
          ],
        ),
        Text(
          latest == null ? '–' : formatDuration(latest.duration),
          style: text.displaySmall,
        ),
        const SizedBox(height: 4),
        Text(note, style: text.bodyLarge),
        const SizedBox(height: 18),
        SleepWeekChart(
          records: app.sleepRecords,
          goalHours: app.sleepGoalHours,
          now: app.now,
        ),
      ],
    );
  }

  Widget _record(AppController app, SleepRecord record) {
    return SwipeToDelete(
      key: ValueKey('sleep_${record.id}'),
      id: 'sleep_${record.id}',
      label: 'Sleep record',
      onDelete: () => app.deleteSleep(record.id),
      onUndo: () => app.saveSleep(record),
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: () => editSleep(context, existing: record),
        child: ListTile(
          leading: const CandyIcon(Icons.bedtime_rounded, Candy.pink),
          title: Text(formatDate(record.wakeTime, now: app.now)),
          subtitle: Text(
            '${formatTime(record.sleepTime)} – ${formatTime(record.wakeTime)}'
            ' • ${sleepQuality(record.duration)}',
          ),
          trailing: Text(
            formatDuration(record.duration),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
    );
  }
}
