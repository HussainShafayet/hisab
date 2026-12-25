import 'package:flutter/material.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/fonts.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/readable_width.dart';

/// Material 3 light and dark themes generated from a single seed color.
///
/// `abstract final class` is the Dart 3 idiom for a namespace of static members:
/// it can neither be instantiated nor extended.
abstract final class AppTheme {
  static const _seed = Palette.teal;

  static ThemeData light() => _build(Brightness.light, FinanceColors.light);

  static ThemeData dark() => _build(Brightness.dark, FinanceColors.dark);

  static ThemeData _build(Brightness brightness, FinanceColors finance) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [finance],
      fontFamilyFallback: const [banglaFont],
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
}
