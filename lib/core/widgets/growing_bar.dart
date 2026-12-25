import 'package:flutter/material.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/motion.dart';

/// A progress bar with rounded ends that fills up to [value] when it first
/// shows, and moves from the old to the new value when it changes.
///
/// A bar that comes into view because the list was scrolled is already full to
/// its value, so scrolling (down, or back up) never plays the filling. With
/// animations off it is always at its value.
class GrowingBar extends StatelessWidget {
  const GrowingBar({
    required this.value,
    this.minHeight,
    this.color,
    this.backgroundColor,
    this.radius = 4,
    this.barKey,
    super.key,
  });

  /// 0 (empty) to 1 (full).
  final double value;
  final double? minHeight;
  final Color? color;
  final Color? backgroundColor;
  final double radius;

  /// The key of the `LinearProgressIndicator`, for tests.
  final Key? barKey;

  @override
  Widget build(BuildContext context) {
    return AnimatedFraction(
      value: value,
      duration: Motion.grow,
      builder: (context, shown) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: LinearProgressIndicator(
          key: barKey,
          value: shown,
          minHeight: minHeight,
          color: color,
          backgroundColor: backgroundColor,
        ),
      ),
    );
  }
}
