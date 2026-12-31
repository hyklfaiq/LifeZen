import 'dart:async';

import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../app/candy.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../utils/schedule_colors.dart';
import '../utils/schedule_lookup.dart';
import '../widgets/blocks.dart';
import '../widgets/common.dart';
import 'imaluum_import_page.dart';
import 'schedule/class_editor.dart';
import 'schedule/schedule_exporter.dart';
import 'schedule/timetable_grid.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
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

  void _import(AppController app) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Theme(
          data: AppTheme.page(Candy.tangerine, Theme.of(context).brightness),
          child: ImaluumImportPage(onImport: app.importMeetings),
        ),
      ),
    );
  }

  Future<void> _clear(AppController app) async {
    final confirmed = await confirm(
      context,
      title: 'Clear the schedule?',
      message:
          'This removes all ${app.schedule.length} classes. '
          'This cannot be undone.',
      action: 'Clear',
    );
    if (confirmed) await app.clearSchedule();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final isEmpty = app.schedule.isEmpty;
    final untimed = app.schedule.where((e) => !e.hasTime).toList();

    final today = app.schedule
        .where((e) => e.hasTime && e.repeatDays.contains(app.now.weekday))
        .length;

    return Column(
      children: [
        HeroBlock(
          art: BlockArt.stripes,
          bottomPadding: 20,
          child: PageHeader(
            title: 'Schedule',
            subtitle: isEmpty
                ? null
                : switch (today) {
                    0 => 'No classes today',
                    1 => '1 class today',
                    _ => '$today classes today',
                  },
            actions: [
              MenuAnchor(
                builder: (_, menu, _) => IconButton(
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                  tooltip: 'More options',
                  icon: const Icon(Icons.more_vert),
                ),
                menuChildren: [
                  MenuItemButton(
                    leadingIcon: const Icon(Icons.download_outlined),
                    onPressed: () => _import(app),
                    child: const Text("Import from i-Ma'luum"),
                  ),
                  MenuItemButton(
                    leadingIcon: const Icon(Icons.ios_share_outlined),
                    onPressed: isEmpty
                        ? null
                        : () => exportSchedule(
                            context,
                            schedule: app.schedule,
                            firstDayOfWeek: app.firstDayOfWeek,
                          ),
                    child: const Text('Export'),
                  ),
                  MenuItemButton(
                    leadingIcon: Icon(
                      app.scheduleZoom
                          ? Icons.fit_screen_outlined
                          : Icons.zoom_in_outlined,
                    ),
                    onPressed: () => app.setScheduleZoom(!app.scheduleZoom),
                    child: Text(
                      app.scheduleZoom ? 'Fit week to screen' : 'Detailed view',
                    ),
                  ),
                  MenuItemButton(
                    leadingIcon: const Icon(Icons.delete_outline),
                    onPressed: isEmpty ? null : () => _clear(app),
                    child: const Text('Clear schedule'),
                  ),
                ],
              ),
              IconButton.filled(
                onPressed: () => editClass(context),
                tooltip: 'Add class',
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        if (untimed.isNotEmpty) _untimed(untimed, subjectColors(app.schedule)),
        Expanded(
          child: SafeArea(
            top: false,
            bottom: false,
            child: isEmpty
                ? _empty(app)
                : app.scheduleZoom
                ? _DetailedTimetable(app: app)
                : _fitted(app),
          ),
        ),
      ],
    );
  }

  Widget _empty(AppController app) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const CandyIcon(
            Icons.calendar_view_week_rounded,
            Candy.tangerine,
            size: 88,
          ),
          const SizedBox(height: 20),
          Text(
            'No classes yet',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            "Bring in your timetable from i-Ma'luum, or add classes yourself.",
            textAlign: TextAlign.center,
            style: mutedStyle(context, size: 16),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => _import(app),
            child: const Text("Import from i-Ma'luum"),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => editClass(context),
            child: const Text('Add a class'),
          ),
        ],
      ),
    ),
  );

  Widget _fitted(AppController app) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: TimetableGrid(
        schedule: app.schedule,
        firstDayOfWeek: app.firstDayOfWeek,
        dayWidth: (constraints.maxWidth - TimetableGrid.timeWidth - 8) / 7,
        compact: constraints.maxWidth < 760,
        now: app.now,
        onTap: (item) => editClass(context, existing: item),
      ),
    ),
  );

  Widget _untimed(List<ScheduleItem> items, Map<String, Candy> colors) {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          Center(child: Text('No fixed time', style: mutedStyle(context))),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Center(
                child: Builder(
                  builder: (context) {
                    final candy = colors[subjectKeyForScheduleItem(item)]!;
                    final code = item.courseCode?.trim() ?? '';
                    return ActionChip(
                      label: Text(code.isEmpty ? subjectOf(item) : code),
                      tooltip: subjectOf(item),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: candy.ink,
                      ),
                      backgroundColor: candy.block,
                      side: BorderSide.none,
                      onPressed: () => editClass(context, existing: item),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Full class details with pinch zoom. Opens on today's column.
class _DetailedTimetable extends StatefulWidget {
  const _DetailedTimetable({required this.app});

  final AppController app;

  @override
  State<_DetailedTimetable> createState() => _DetailedTimetableState();
}

class _DetailedTimetableState extends State<_DetailedTimetable> {
  static const _dayWidth = 130.0;

  final _transform = TransformationController();
  bool _positioned = false;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final grid = TimetableGrid(
      schedule: app.schedule,
      firstDayOfWeek: app.firstDayOfWeek,
      dayWidth: _dayWidth,
      compact: false,
      now: app.now,
      onTap: (item) => editClass(context, existing: item),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_positioned) {
          _positioned = true;
          final column = (app.now.weekday - app.firstDayOfWeek + 7) % 7;
          final overflow = grid.size.width - constraints.maxWidth;
          if (overflow > 0) {
            final x = (column * _dayWidth).clamp(0.0, overflow);
            _transform.value = Matrix4.translationValues(-x, 0, 0);
          }
        }
        return ClipRect(
          child: InteractiveViewer(
            transformationController: _transform,
            constrained: false,
            minScale: 0.35,
            maxScale: 3,
            boundaryMargin: const EdgeInsets.all(80),
            child: grid,
          ),
        );
      },
    );
  }
}
