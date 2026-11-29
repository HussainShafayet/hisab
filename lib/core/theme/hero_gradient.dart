import 'package:flutter/material.dart';

/// The ground of the big cards with white text on them (the total balance on
/// Home, the total on Accounts). White needs a dark ground in both themes, but
/// the dark theme's primary is a light teal, so there the card keeps the brand
/// teal instead.
LinearGradient heroGradient(ThemeData theme) {
  final base = theme.brightness == Brightness.dark
      ? const Color(0xFF00695C)
      : theme.colorScheme.primary;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [base, Color.lerp(base, Colors.black, 0.45)!],
  );
}
