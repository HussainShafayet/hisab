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

/// The look of a top card: the [heroGradient], rounded corners, and in the
/// light theme a soft shadow in its own teal so it lifts off the page.
BoxDecoration heroDecoration(ThemeData theme) {
  final gradient = heroGradient(theme);
  return BoxDecoration(
    borderRadius: BorderRadius.circular(28),
    gradient: gradient,
    boxShadow: theme.brightness == Brightness.dark
        ? null
        : [
            BoxShadow(
              color: gradient.colors.first.withValues(alpha: 0.30),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
  );
}
