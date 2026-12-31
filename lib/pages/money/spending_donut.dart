import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/candy.dart';
import '../../utils/app_helpers.dart';

/// Share of the month's spending per category. Tap a slice to read it.
class SpendingDonut extends StatefulWidget {
  const SpendingDonut({super.key, required this.amounts});

  /// Category and amount, largest first. Every amount is above zero.
  final List<(String, double)> amounts;

  @override
  State<SpendingDonut> createState() => _SpendingDonutState();
}

class _SpendingDonutState extends State<SpendingDonut> {
  static const _size = 220.0;
  static const _thickness = 46.0;
  static const _radius = (_size - _thickness) / 2;
  static const _iconSize = 22.0;

  String? _selected;

  double get _total => widget.amounts.fold(0, (sum, a) => sum + a.$2);

  /// Start and sweep of every slice, clockwise from the top.
  List<(String, double, double)> _slices() {
    final total = _total;
    var start = 0.0;
    return [
      for (final (category, amount) in widget.amounts)
        () {
          final sweep = amount / total * 2 * pi;
          final slice = (category, start, sweep);
          start += sweep;
          return slice;
        }(),
    ];
  }

  void _tap(Offset position) {
    final offset = position - const Offset(_size / 2, _size / 2);
    String? hit;
    if (offset.distance > _radius - _thickness / 2 &&
        offset.distance < _size / 2 + 8) {
      final angle = (atan2(offset.dy, offset.dx) + pi / 2) % (2 * pi);
      hit = _slices()
          .where((s) => angle >= s.$2 && angle < s.$2 + s.$3)
          .firstOrNull
          ?.$1;
    }
    if (hit != null) HapticFeedback.selectionClick();
    // A second tap, or a tap in the middle, goes back to the total.
    setState(() => _selected = hit == _selected ? null : hit);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = _total;
    final slices = _slices();
    // The selected category may be missing after the month changes.
    final selected = widget.amounts.where((a) => a.$1 == _selected).firstOrNull;

    return Semantics(
      label:
          'Spending by category. '
          '${widget.amounts.map((a) => '${a.$1} ${_percent(a.$2 / total)}').join(', ')}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => _tap(details.localPosition),
        child: SizedBox.square(
          dimension: _size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size.square(_size),
                painter: _DonutPainter(slices, selected?.$1, _thickness),
              ),
              for (final (category, start, sweep) in slices)
                // Only where the slice is long enough to hold the icon.
                if (sweep * _radius > _iconSize + 10)
                  Positioned(
                    left:
                        _size / 2 +
                        sin(start + sweep / 2) * _radius -
                        _iconSize / 2,
                    top:
                        _size / 2 -
                        cos(start + sweep / 2) * _radius -
                        _iconSize / 2,
                    child: Icon(
                      categoryIcon(category),
                      size: _iconSize,
                      color: selected == null || selected.$1 == category
                          ? categoryCandy(category).ink
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              SizedBox(
                width: _size - _thickness * 2 - 20,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text(selected?.$1 ?? 'Total', style: text.titleSmall),
                      Text(
                        formatMoney(selected?.$2 ?? total),
                        style: text.titleLarge,
                      ),
                      if (selected != null)
                        Text(
                          _percent(selected.$2 / total),
                          style: text.titleSmall,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _percent(double share) =>
      share < 0.01 ? 'under 1%' : '${(share * 100).round()}%';
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.slices, this.selected, this.thickness);

  final List<(String, double, double)> slices;
  final String? selected;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (size.width - thickness) / 2;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: radius,
    );
    final gap = slices.length == 1 ? 0.0 : 4 / radius;
    for (final (category, start, sweep) in slices) {
      final dim = selected != null && selected != category;
      canvas.drawArc(
        rect,
        start - pi / 2 + gap / 2,
        // Tiny amounts still get a visible sliver.
        max(sweep - gap, 0.015),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..color = categoryCandy(
            category,
          ).block.withValues(alpha: dim ? 0.25 : 1),
      );
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}
