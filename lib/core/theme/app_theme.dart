import 'package:flutter/material.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/fonts.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/readable_width.dart';

/// The light and dark themes: the brand teal on khata paper by day and on dark
/// green ink by night, with the coin's gold as the second color.
///
/// `abstract final class` is the Dart 3 idiom for a namespace of static members:
/// it can neither be instantiated nor extended.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light, FinanceColors.light);

  static ThemeData dark() => _build(Brightness.dark, FinanceColors.dark);

  static ThemeData _build(Brightness brightness, FinanceColors finance) {
    final scheme = _scheme(brightness);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [finance],
      fontFamily: appFont,
      appBarTheme: const AppBarTheme(centerTitle: false),
      // Five tabs on a 360 dp wide phone leave 72 dp each, and the default
      // label size wraps "Transactions" onto two lines.
      navigationBarTheme: NavigationBarThemeData(
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            letterSpacing: 0,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
      ),
      // Screens fade and drift in, instead of the plain zoom.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          // A page of one column stays readable on a tablet.
          TargetPlatform.android: ReadablePageTransitions(
            FadeForwardsPageTransitionsBuilder(),
          ),
        },
      ),
      // Rounder than the default, to feel friendlier.
      cardTheme: CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: Corners.card),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: Corners.hero),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        // The coin's gold, so adding stands apart from the teal.
        backgroundColor: Palette.gold,
        foregroundColor: Palette.onGold,
        shape: RoundedRectangleBorder(borderRadius: Corners.card),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: Corners.small),
      ),
    );
  }

  /// Material's scheme for the brand teal, with grounds and gold of our own.
  static ColorScheme _scheme(Brightness brightness) {
    final base = ColorScheme.fromSeed(
      seedColor: Palette.teal,
      brightness: brightness,
    );
    return brightness == Brightness.light
        ? base.copyWith(
            surface: const Color(0xFFFBF8F0),
            surfaceBright: const Color(0xFFFBF8F0),
            surfaceDim: const Color(0xFFDDD8CA),
            surfaceContainerLowest: const Color(0xFFFFFFFF),
            surfaceContainerLow: const Color(0xFFF6F2E7),
            surfaceContainer: const Color(0xFFF1ECDF),
            surfaceContainerHigh: const Color(0xFFECE7D9),
            surfaceContainerHighest: const Color(0xFFE7E1D2),
            outlineVariant: const Color(0xFFCDC8B8),
            tertiary: const Color(0xFF7A5600),
            onTertiary: const Color(0xFFFFFFFF),
            tertiaryContainer: Palette.pill,
            onTertiaryContainer: Palette.onPill,
          )
        : base.copyWith(
            surface: const Color(0xFF0B1512),
            surfaceBright: const Color(0xFF2F3E39),
            surfaceDim: const Color(0xFF0B1512),
            surfaceContainerLowest: const Color(0xFF070F0D),
            surfaceContainerLow: const Color(0xFF121E1A),
            surfaceContainer: const Color(0xFF16241F),
            surfaceContainerHigh: const Color(0xFF1E2D28),
            surfaceContainerHighest: const Color(0xFF283832),
            outlineVariant: const Color(0xFF3A4A44),
            tertiary: Palette.gold,
            onTertiary: Palette.onPill,
            tertiaryContainer: const Color(0xFF574200),
            onTertiaryContainer: Palette.pill,
          );
  }
}
