import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/models.dart';
import '../../services/schedule_export/schedule_export.dart';
import '../../widgets/common.dart';
import 'timetable_grid.dart';

enum ExportFormat {
  ics(
    'Calendar (.ics)',
    'For Google, Apple or Outlook Calendar',
    'text/calendar',
    Icons.calendar_month_outlined,
  ),
  csv(
    'Spreadsheet (.csv)',
    'For Excel or Google Sheets',
    'text/csv',
    Icons.table_chart_outlined,
  ),
  png(
    'Image (.png)',
    'A picture of your week',
    'image/png',
    Icons.image_outlined,
  );

  const ExportFormat(this.title, this.subtitle, this.mimeType, this.icon);

  final String title;
  final String subtitle;
  final String mimeType;
  final IconData icon;
}

/// Lets the user share the timetable, or save it on the device.
Future<void> exportSchedule(
  BuildContext context, {
  required List<ScheduleItem> schedule,
  required int firstDayOfWeek,
}) async {
  final choice = await showAppSheet<(ExportFormat, bool)>(
    context,
    const _ExportSheet(),
  );
  if (choice == null || !context.mounted) return;
  final (format, save) = choice;

  final now = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  final name =
      'LifeZen_Schedule_${now.year}${two(now.month)}${two(now.day)}_'
      '${two(now.hour)}${two(now.minute)}';
  final fileName = '$name.${format.name}';

  try {
    final Uint8List? image;
    if (format == ExportFormat.png) {
      image = await _capture(
        context,
        TimetableGrid(
          schedule: schedule,
          firstDayOfWeek: firstDayOfWeek,
          dayWidth: 130,
          compact: false,
        ),
      );
    } else {
      image = null;
    }

    if (save && image != null) {
      await Gal.putImageBytes(image, album: 'LifeZen', name: name);
      if (context.mounted) {
        showMessage(context, 'Saved to the LifeZen album in your gallery.');
      }
      return;
    }

    final folder = save
        ? await getDownloadsDirectory() ??
              await getApplicationDocumentsDirectory()
        : await getTemporaryDirectory();
    final file = File('${folder.path}/$fileName');
    if (image != null) {
      await file.writeAsBytes(image);
    } else {
      await file.writeAsString(
        format == ExportFormat.ics
            ? ScheduleExport.buildIcs(schedule)
            : ScheduleExport.buildCsv(schedule),
      );
    }

    if (save) {
      if (context.mounted) showMessage(context, 'Saved to ${file.path}');
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: format.mimeType, name: fileName)],
      ),
    );
  } catch (e) {
    debugPrint('Schedule export failed: $e');
    if (context.mounted) {
      showMessage(context, 'Could not export the schedule. Please try again.');
    }
  }
}

/// Draws the whole timetable off screen, so the image does not depend on the
/// current scroll position or zoom.
Future<Uint8List> _capture(BuildContext context, TimetableGrid grid) async {
  final key = GlobalKey();
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: -grid.size.width - 100,
      top: 0,
      child: IgnorePointer(
        child: RepaintBoundary(
          key: key,
          child: Material(child: grid),
        ),
      ),
    ),
  );
  Overlay.of(context).insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    entry.remove();
  }
}

class _ExportSheet extends StatelessWidget {
  const _ExportSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 8, 16),
        children: [
          Text(
            'Export schedule',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (final format in ExportFormat.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(format.icon),
              title: Text(format.title),
              subtitle: Text(format.subtitle),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context, (format, true)),
                    tooltip: 'Save to device',
                    icon: const Icon(Icons.save_alt_outlined),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context, (format, false)),
                    tooltip: 'Share',
                    icon: const Icon(Icons.share_outlined),
                  ),
                ],
              ),
              onTap: () => Navigator.pop(context, (format, false)),
            ),
        ],
      ),
    );
  }
}
