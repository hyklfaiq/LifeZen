import 'package:flutter/material.dart';

/// A two-tone colour: dark [ink] on a bright [block], plus a mid-tone
/// [accent] for text and controls on light cards.
class Candy {
  const Candy(this.block, this.ink, this.accent);

  final Color block;
  final Color ink;
  final Color accent;

  static const sky = Candy(
    Color(0xFF86C5FF),
    Color(0xFF0A2A4D),
    Color(0xFF1B5FBF),
  );
  static const lilac = Candy(
    Color(0xFFC9AEFF),
    Color(0xFF2C1460),
    Color(0xFF6B3FD1),
  );
  static const tangerine = Candy(
    Color(0xFFFFA45C),
    Color(0xFF471C00),
    Color(0xFFB04600),
  );
  static const pink = Candy(
    Color(0xFFFFA3C7),
    Color(0xFF500E2E),
    Color(0xFFBF2460),
  );
  static const mint = Candy(
    Color(0xFF8EE59B),
    Color(0xFF0A3A19),
    Color(0xFF1B7437),
  );
  static const sun = Candy(
    Color(0xFFFFD84D),
    Color(0xFF3F2E00),
    Color(0xFF856000),
  );
  static const teal = Candy(
    Color(0xFF74E3D6),
    Color(0xFF00352F),
    Color(0xFF00736A),
  );
  static const stone = Candy(
    Color(0xFFD9D2C7),
    Color(0xFF322C24),
    Color(0xFF6B6256),
  );

  static const all = [sky, lilac, tangerine, pink, mint, sun, teal, stone];

  /// Background and foreground of the large block at the top of a page. Dark
  /// mode swaps the two tones, so it does not glare. Smaller cards and icons
  /// use [ink] on [block] in both modes.
  Color heroFill(Brightness b) => b == Brightness.light ? block : ink;
  Color onHeroFill(Brightness b) => b == Brightness.light ? ink : block;

  /// For bars, icons and text on a card.
  Color mark(Brightness b) => b == Brightness.light ? accent : block;
}

Candy categoryCandy(String category) => switch (category) {
  'Food' => Candy.tangerine,
  'Transport' => Candy.sky,
  'Education' => Candy.lilac,
  'Entertainment' => Candy.pink,
  'Shopping' => Candy.teal,
  'Utility' => Candy.sun,
  'Transfer' => Candy.mint,
  _ => Candy.stone,
};

Candy habitCandy(String icon) => switch (icon) {
  'water' => Candy.sky,
  'exercise' => Candy.tangerine,
  'read' => Candy.lilac,
  'pray' => Candy.teal,
  'sleep' => Candy.sun,
  'food' => Candy.pink,
  _ => Candy.mint,
};
