import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../models/models.dart';
import '../../state/app_controller.dart';
import '../../utils/app_helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/goal_avatar.dart';

/// Opens the savings goal form and saves the result.
Future<void> editSavingsGoal(
  BuildContext context, {
  SavingsGoal? existing,
}) async {
  final app = AppScope.of(context);
  final result = await showAppSheet<Object>(
    context,
    SavingsEditor(existing: existing),
  );
  if (result is SavingsGoal) await app.saveSavingsGoal(result);
  if (result == SavingsEditor.delete && existing != null) {
    await app.deleteSavingsGoal(existing.id);
    if (context.mounted) {
      showUndo(context, 'Goal deleted', () => app.saveSavingsGoal(existing));
    }
  }
}

class SavingsEditor extends StatefulWidget {
  const SavingsEditor({super.key, this.existing});

  static const delete = 'delete';

  final SavingsGoal? existing;

  @override
  State<SavingsEditor> createState() => _SavingsEditorState();
}

class _SavingsEditorState extends State<SavingsEditor> {
  late final SavingsGoal? _old = widget.existing;
  late final _name = TextEditingController(text: _old?.name);
  late final _target = TextEditingController(
    text: _old?.targetAmount.toStringAsFixed(2),
  );
  late String? _imagePath = _old?.imagePath;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 80,
      );
      if (picked == null) return;

      // The picker returns a temporary file that Android may clear.
      final folder = await getApplicationDocumentsDirectory();
      final copy = await File(picked.path).copy(
        '${folder.path}/goal_${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      if (mounted) setState(() => _imagePath = copy.path);
    } catch (e) {
      debugPrint('Could not use the picked photo: $e');
      if (mounted) setState(() => _error = 'Could not use that photo.');
    }
  }

  void _save() {
    final name = _name.text.trim();
    final target = parseAmount(_target.text);
    if (name.isEmpty || target == null || target <= 0) {
      setState(
        () => _error = name.isEmpty
            ? 'Enter a name for the goal.'
            : 'Enter a target above zero.',
      );
      return;
    }
    Navigator.pop(
      context,
      SavingsGoal(
        id: _old?.id ?? '',
        name: name,
        targetAmount: target,
        currentAmount: _old?.currentAmount ?? 0,
        imagePath: _imagePath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: _old == null ? 'New savings goal' : 'Edit savings goal',
      error: _error,
      onSave: _save,
      onDelete: _old == null
          ? null
          : () => Navigator.pop(context, SavingsEditor.delete),
      children: [
        Row(
          children: [
            GoalAvatar(imagePath: _imagePath, radius: 32),
            const SizedBox(width: 12),
            TextButton(
              onPressed: _pickImage,
              child: Text(_imagePath == null ? 'Add photo' : 'Change photo'),
            ),
            if (_imagePath != null)
              TextButton(
                onPressed: () => setState(() => _imagePath = null),
                child: const Text('Remove'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          autofocus: _old == null,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Goal',
            hintText: 'e.g. New laptop',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _target,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Target amount',
            prefixText: 'RM ',
          ),
          onSubmitted: (_) => _save(),
        ),
      ],
    );
  }
}
