import 'package:flutter/material.dart';

import 'candy.dart';

/// Remembers which colour a theme was built from, so a sheet opened from
/// inside a colour block can go back to the page theme.
class CandyTheme extends ThemeExtension<CandyTheme> {
  const CandyTheme(this.candy);

  final Candy candy;

  static Candy of(BuildContext context) =>
      Theme.of(context).extension<CandyTheme>()!.candy;

  @override
  CandyTheme copyWith() => this;

  @override
  CandyTheme lerp(CandyTheme? other, double t) => t < 0.5 ? this : other!;
}

/// Bright colour blocks on warm paper. Each tab has its own [Candy].
abstract final class AppTheme {
  static const _error = Color(0xFFB3261E);
  static const _errorDark = Color(0xFFFFB4AB);

  static final _pages = <(Candy, Brightness), ThemeData>{};
  static final _blocks = <(Candy, Brightness), ThemeData>{};

  /// Theme for page content, forms and dialogs.
  static ThemeData page(Candy candy, Brightness brightness) =>
      _pages[(candy, brightness)] ??= _build(
        candy,
        brightness == Brightness.light ? _light(candy) : _dark(candy),
      );

  /// Theme for anything placed on a filled colour block. The light version is
  /// dark ink on a bright block, the dark version is the reverse.
  static ThemeData block(Candy candy, Brightness brightness) =>
      _blocks[(candy, brightness)] ??= _build(
        candy,
        _onBlock(candy, brightness),
      );

  static ColorScheme _light(Candy candy) =>
      ColorScheme.fromSeed(seedColor: candy.accent).copyWith(
        primary: candy.accent,
        onPrimary: Colors.white,
        primaryContainer: candy.block,
        onPrimaryContainer: candy.ink,
        secondaryContainer: candy.block,
        onSecondaryContainer: candy.ink,
        surface: const Color(0xFFFFF8EE),
        onSurface: const Color(0xFF26211B),
        onSurfaceVariant: const Color(0xFF665E54),
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: const Color(0xFFF8F0E4),
        surfaceContainerHigh: Colors.white,
        surfaceContainerHighest: const Color(0xFFEFE6D8),
        outline: const Color(0xFF94897B),
        outlineVariant: const Color(0xFFE6DCCD),
        error: _error,
      );

  static ColorScheme _dark(Candy candy) =>
      ColorScheme.fromSeed(
        seedColor: candy.accent,
        brightness: Brightness.dark,
      ).copyWith(
        primary: candy.block,
        onPrimary: candy.ink,
        primaryContainer: candy.block,
        onPrimaryContainer: candy.ink,
        secondaryContainer: candy.block,
        onSecondaryContainer: candy.ink,
        surface: const Color(0xFF15120F),
        onSurface: const Color(0xFFF3ECE2),
        onSurfaceVariant: const Color(0xFFBDB3A6),
        surfaceContainerLowest: const Color(0xFF100D0B),
        surfaceContainerLow: const Color(0xFF221E1A),
        surfaceContainer: const Color(0xFF2C2722),
        surfaceContainerHigh: const Color(0xFF2C2722),
        surfaceContainerHighest: const Color(0xFF3A342E),
        outline: const Color(0xFF8E8477),
        outlineVariant: const Color(0xFF3A342E),
        error: _errorDark,
      );

  static ColorScheme _onBlock(Candy candy, Brightness brightness) {
    final fill = candy.heroFill(brightness);
    final ink = candy.onHeroFill(brightness);
    Color tint(double amount) => Color.lerp(fill, ink, amount)!;
    return ColorScheme.fromSeed(
      seedColor: candy.accent,
      brightness: brightness,
    ).copyWith(
      primary: ink,
      onPrimary: fill,
      primaryContainer: tint(0.16),
      onPrimaryContainer: ink,
      secondaryContainer: tint(0.16),
      onSecondaryContainer: ink,
      surface: fill,
      onSurface: ink,
      onSurfaceVariant: tint(0.86),
      surfaceContainerLowest: fill,
      surfaceContainerLow: fill,
      surfaceContainer: fill,
      surfaceContainerHigh: fill,
      surfaceContainerHighest: tint(0.18),
      outline: tint(0.6),
      outlineVariant: tint(0.3),
      // Red is unreadable on some blocks. Warnings there use an icon and
      // words instead.
      error: ink,
    );
  }

  static ThemeData _build(Candy candy, ColorScheme scheme) {
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: 'Nunito',
    );
    final card = scheme.surfaceContainerLow;
    const button = StadiumBorder();
    const buttonSize = Size(64, 50);
    const buttonText = TextStyle(
      fontFamily: 'Fredoka',
      fontSize: 16,
      fontWeight: FontWeight.w500,
    );

    TextStyle display(TextStyle? style, double size, FontWeight weight) =>
        style!.copyWith(
          fontFamily: 'Fredoka',
          fontSize: size,
          fontWeight: weight,
          letterSpacing: 0,
          height: 1.15,
        );

    OutlineInputBorder border(Color color, [double width = 2]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );

    final text = base.textTheme;
    return base.copyWith(
      extensions: [CandyTheme(candy)],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text.copyWith(
        displaySmall: display(text.displaySmall, 46, FontWeight.w600),
        headlineMedium: display(text.headlineMedium, 34, FontWeight.w600),
        headlineSmall: display(text.headlineSmall, 26, FontWeight.w600),
        titleLarge: display(text.titleLarge, 22, FontWeight.w600),
        titleMedium: display(text.titleMedium, 17, FontWeight.w500),
        titleSmall: display(text.titleSmall, 15, FontWeight.w500),
        bodyLarge: text.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
        bodyMedium: text.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
        labelLarge: text.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const CircleBorder(),
        side: BorderSide(color: scheme.outline, width: 2),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: border(Colors.transparent),
        enabledBorder: border(Colors.transparent),
        focusedBorder: border(scheme.primary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: button,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: button,
          textStyle: buttonText,
          side: BorderSide(color: scheme.outlineVariant, width: 2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: buttonText.copyWith(fontSize: 15),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          side: BorderSide(color: scheme.outlineVariant, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant, width: 2),
        backgroundColor: card,
        selectedColor: scheme.primaryContainer,
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: buttonText.copyWith(
          fontSize: 20,
          color: scheme.onPrimaryContainer,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Nunito',
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w900
                : FontWeight.w700,
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: card,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: StadiumBorder(),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
    );
  }
}
