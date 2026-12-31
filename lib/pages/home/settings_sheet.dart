import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/backup_service.dart';
import '../../state/app_controller.dart';
import '../../utils/dates.dart';
import '../../widgets/common.dart';

class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key});

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  static final _feedbackUrl = Uri.parse(
    'https://docs.google.com/forms/d/e/1FAIpQLSfgmgRaRcc4s83nBmCIdOrWDhJ7skS0LKQzZm1pN8VnyV3cCQ/viewform?usp=dialog',
  );

  bool _busy = false;

  /// Outcome of the last action. Shown inside the sheet, because a snack bar
  /// would be hidden behind it.
  String? _status;

  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _busy = true;
      _status = null;
    });
    String? status;
    try {
      status = await action();
    } on FormatException catch (e) {
      status = e.message;
    } catch (e) {
      debugPrint('Settings action failed: $e');
      status = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = status;
    });
  }

  Future<String?> _backUp(AppController app) async {
    final name = 'LifeZen_Backup_${dayKey(DateTime.now())}.json';
    final file = File('${(await getTemporaryDirectory()).path}/$name');
    await file.writeAsString(app.createBackup().encode());
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json', name: name)],
      ),
    );
    return result.status == ShareResultStatus.dismissed
        ? 'Backup cancelled.'
        : null;
  }

  Future<String?> _restore(AppController app) async {
    // No type filter: some Android apps hide .json files behind one.
    final file = await openFile();
    if (file == null) return null;

    final String text;
    try {
      text = utf8.decode(await file.readAsBytes());
    } on FormatException {
      throw const FormatException('This file is not a LifeZen backup.');
    }
    final backup = BackupData.decode(text);
    if (!mounted) return null;

    final confirmed = await confirm(
      context,
      title: 'Replace everything?',
      message:
          'The backup has ${backup.tasks.length} tasks, '
          '${backup.schedule.length} classes and '
          '${backup.expenses.length} expenses. It will replace everything '
          'currently in LifeZen. This cannot be undone.',
      action: 'Replace',
    );
    if (!confirmed) return null;
    await app.restoreBackup(backup);
    return 'Backup restored.';
  }

  Future<String?> _openFeedback() async {
    final opened = await launchUrl(
      _feedbackUrl,
      mode: LaunchMode.externalApplication,
    );
    return opened ? null : 'Could not open the feedback page.';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Settings', style: Theme.of(context).textTheme.titleLarge),
            const FieldLabel('Theme'),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {app.themeMode},
              onSelectionChanged: (s) => app.setThemeMode(s.first),
            ),
            const FieldLabel('Week starts on'),
            DropdownButtonFormField<int>(
              initialValue: app.firstDayOfWeek,
              isExpanded: true,
              items: [
                for (var day = 1; day <= 7; day++)
                  DropdownMenuItem(
                    value: day,
                    child: Text(weekdayNames[day - 1]),
                  ),
              ],
              onChanged: (day) => app.setFirstDayOfWeek(day!),
            ),
            const FieldLabel('Your data'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: !_busy,
              leading: const Icon(Icons.upload_file_outlined),
              title: const Text('Back up'),
              subtitle: const Text(
                'Save everything except goal photos to a file. '
                'The file is not encrypted.',
              ),
              onTap: () => _run(() => _backUp(app)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: !_busy,
              leading: const Icon(Icons.restore_outlined),
              title: const Text('Restore'),
              subtitle: const Text('Replace everything with a backup file'),
              onTap: () => _run(() => _restore(app)),
            ),
            if (_status != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(_status!),
              ),
            const Divider(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.feedback_outlined),
              title: const Text('Send feedback'),
              subtitle: const Text('Report a problem or suggest a feature'),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () => _run(_openFeedback),
            ),
          ],
        ),
      ),
    );
  }
}
