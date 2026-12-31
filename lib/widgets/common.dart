import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_theme.dart';
import 'blocks.dart';

/// Scrolling page that opens with a colour block. Content is capped in width
/// so it stays readable on tablets and in landscape.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    required this.art,
    this.hero,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final BlockArt art;

  /// Content of the colour block, below the title. Receives a context that
  /// has the block's theme.
  final WidgetBuilder? hero;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            HeroBlock(
              art: art,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: title,
                    subtitle: subtitle,
                    actions: actions,
                  ),
                  if (hero != null) ...[
                    const SizedBox(height: 18),
                    Builder(builder: hero!),
                  ],
                ],
              ),
            ),
            for (final child in children) _PageItem(key: child.key, child),
          ],
        ),
        // Keeps scrolled content from running under the status bar icons.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: MediaQuery.paddingOf(context).top,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlayStyle(brightness),
            child: ColoredBox(
              color: CandyTheme.of(context).heroFill(brightness),
            ),
          ),
        ),
      ],
    );
  }
}

class _PageItem extends StatelessWidget {
  const _PageItem(this.child, {super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    bottom: false,
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.headlineMedium),
              if (subtitle != null)
                Text(subtitle!, style: mutedStyle(context, size: 15)),
            ],
          ),
        ),
        for (final action in actions) ...[const SizedBox(width: 4), action],
      ],
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          children: [
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

TextStyle mutedStyle(BuildContext context, {double size = 13}) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight.w600,
  color: Theme.of(context).colorScheme.onSurfaceVariant,
);

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Padding(padding: padding, child: child),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(22),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            CandyIcon(icon, CandyTheme.of(context), size: 60),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 14),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Chunky progress bar that slides to its new value.
class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.value, this.color});

  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0.0, 1.0).toDouble()),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (_, value, _) => LinearProgressIndicator(
        value: value,
        minHeight: 12,
        color: color ?? scheme.primary,
        backgroundColor: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}

/// Swipe left to delete, with an Undo action instead of a confirmation.
class SwipeToDelete extends StatelessWidget {
  const SwipeToDelete({
    super.key,
    required this.id,
    required this.label,
    required this.onDelete,
    required this.onUndo,
    required this.child,
  });

  final Object id;
  final String label;
  final VoidCallback onDelete;
  final VoidCallback onUndo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey(id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
        ),
        onDismissed: (_) {
          onDelete();
          showUndo(context, '$label deleted', onUndo);
        },
        child: child,
      ),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void showUndo(BuildContext context, String message, VoidCallback onUndo) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
        persist: false,
        action: SnackBarAction(label: 'Undo', onPressed: onUndo),
      ),
    );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final candy = CandyTheme.of(context);
  final result = await showDialog<bool>(
    context: Navigator.of(context).context,
    builder: (dialogContext) => Theme(
      data: AppTheme.page(candy, Theme.of(dialogContext).brightness),
      child: AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

/// Opens [sheet] in the colour of the page it came from.
///
/// It is opened from the navigator, not from [context], because that context
/// can carry the two-tone theme of a colour block. This also lets the sheet
/// follow a light/dark change while it is open.
Future<T?> showAppSheet<T>(BuildContext context, Widget sheet) {
  final candy = CandyTheme.of(context);
  return showModalBottomSheet<T>(
    context: Navigator.of(context).context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => Theme(
      data: AppTheme.page(candy, Theme.of(sheetContext).brightness),
      child: sheet,
    ),
  );
}

/// Shared layout for every add/edit form.
class FormSheet extends StatelessWidget {
  const FormSheet({
    super.key,
    required this.title,
    required this.onSave,
    this.saveLabel = 'Save',
    this.onDelete,
    this.error,
    required this.children,
  });

  final String title;
  final VoidCallback onSave;
  final String saveLabel;
  final VoidCallback? onDelete;
  final String? error;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    onPressed: onDelete,
                    tooltip: 'Delete',
                    icon: Icon(Icons.delete_outline, color: scheme.error),
                  ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(error!, style: TextStyle(color: scheme.error)),
                  ),
                FilledButton(onPressed: onSave, child: Text(saveLabel)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small heading above a group of controls in a form.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

/// A form row that opens a picker, with an optional clear button.
class PickerTile extends StatelessWidget {
  const PickerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
      trailing: onClear == null
          ? const Icon(Icons.chevron_right)
          : IconButton(
              onPressed: onClear,
              tooltip: 'Clear ${label.toLowerCase()}',
              icon: const Icon(Icons.close, size: 20),
            ),
      onTap: onTap,
    );
  }
}

/// Weekday selector used by classes and habits.
class WeekdayPicker extends StatelessWidget {
  const WeekdayPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final List<int> selected;
  final ValueChanged<List<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Wrap(
      spacing: 6,
      children: [
        for (var day = 1; day <= 7; day++)
          FilterChip(
            label: Text(labels[day - 1]),
            showCheckmark: false,
            selected: selected.contains(day),
            onSelected: (on) => onChanged(
              on
                  ? ([...selected, day]..sort())
                  : selected.where((d) => d != day).toList(),
            ),
          ),
      ],
    );
  }
}
