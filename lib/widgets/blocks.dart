import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_theme.dart';
import '../app/candy.dart';

enum BlockArt { lotus, squares, stripes, coins }

SystemUiOverlayStyle overlayStyle(Brightness brightness) =>
    brightness == Brightness.light
    ? SystemUiOverlayStyle.dark
    : SystemUiOverlayStyle.light;

/// The colour block at the top of every page. It runs edge to edge, behind
/// the status bar, and everything inside picks up the two-tone theme.
class HeroBlock extends StatelessWidget {
  const HeroBlock({
    super.key,
    required this.art,
    required this.child,
    this.bottomPadding = 28,
  });

  final BlockArt art;
  final Widget child;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final candy = CandyTheme.of(context);
    final ink = candy.onHeroFill(brightness);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle(brightness),
      child: Theme(
        data: AppTheme.block(candy, brightness),
        child: Material(
          color: candy.heroFill(brightness),
          textStyle: AppTheme.block(
            candy,
            brightness,
          ).textTheme.bodyMedium?.copyWith(color: ink),
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(36),
          ),
          child: CustomPaint(
            painter: _ArtPainter(art, ink.withValues(alpha: 0.09)),
            child: SafeArea(
              bottom: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A smaller filled card in any [Candy], bright in both light and dark mode.
class BlockCard extends StatelessWidget {
  const BlockCard({
    super.key,
    required this.candy,
    required this.builder,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });

  final Candy candy;

  /// Receives a context that has the block's own theme.
  final WidgetBuilder builder;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.block(candy, Brightness.light);
    return Pressable(
      onTap: onTap,
      color: candy.block,
      child: Theme(
        data: theme,
        child: DefaultTextStyle(
          style: theme.textTheme.bodyMedium!,
          child: IconTheme(
            data: IconThemeData(color: candy.ink),
            child: Padding(
              padding: padding,
              child: Builder(builder: builder),
            ),
          ),
        ),
      ),
    );
  }
}

/// A card that squeezes slightly while it is held down.
class Pressable extends StatefulWidget {
  const Pressable({super.key, this.onTap, this.color, required this.child});

  final VoidCallback? onTap;
  final Color? color;
  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _down && !MediaQuery.disableAnimationsOf(context) ? 0.965 : 1,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      child: Card(
        color: widget.color,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (down) => setState(() => _down = down),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Icon in a rounded two-tone tile.
class CandyIcon extends StatelessWidget {
  const CandyIcon(this.icon, this.candy, {super.key, this.size = 44});

  final IconData icon;
  final Candy candy;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: candy.block,
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(icon, size: size * 0.52, color: candy.ink),
    );
  }
}

/// Oversized shapes in the corner of a block.
class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.art, this.color);

  final BlockArt art;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    switch (art) {
      case BlockArt.lotus:
        // The lotus from the LifeZen logo, half out of frame.
        canvas.translate(size.width - 70, size.height + 24);
        for (final degrees in [-68, -34, 0, 34, 68]) {
          canvas.save();
          canvas.rotate(degrees * pi / 180);
          canvas.drawPath(
            Path()
              ..quadraticBezierTo(-58, -92, 0, -190)
              ..quadraticBezierTo(58, -92, 0, 0),
            paint,
          );
          canvas.restore();
        }
      case BlockArt.squares:
        for (final (x, y, side, turn) in [
          (size.width - 30, 46.0, 120.0, 0.3),
          (6.0, size.height - 30, 110.0, -0.35),
        ]) {
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(turn);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: side, height: side),
              const Radius.circular(30),
            ),
            paint,
          );
          canvas.restore();
        }
      case BlockArt.stripes:
        paint
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 4; i++) {
          final x = size.width - 150 + i * 46.0;
          canvas.drawLine(
            Offset(x, size.height + 30),
            Offset(x + 80, -30),
            paint,
          );
        }
      case BlockArt.coins:
        canvas.drawCircle(Offset(size.width - 24, size.height - 40), 96, paint);
        canvas.drawCircle(Offset(size.width - 130, size.height), 56, paint);
        canvas.drawCircle(Offset(size.width - 20, 40), 38, paint);
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art || old.color != color;
}
