import 'package:flutter/material.dart';
import 'package:hishab/core/widgets/motion.dart';

/// A progress bar with rounded ends that fills up to [value] when it first
/// shows, and moves from the old to the new value when it changes.
///
/// A bar that comes into view because the list was scrolled is already full to
/// its value, so scrolling (down, or back up) never plays the filling. With
/// animations off it is always at its value.
class GrowingBar extends StatefulWidget {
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
  State<GrowingBar> createState() => _GrowingBarState();
}

class _GrowingBarState extends State<GrowingBar> {
  /// Whether the list around the bar was already scrolled when it was built.
  late final bool _scrolledTo;

  @override
  void initState() {
    super.initState();
    final position = context
        .findAncestorStateOfType<ScrollableState>()
        ?.position;
    _scrolledTo = position != null && position.hasPixels && position.pixels > 0;
  }

  Widget _bar(double value) => ClipRRect(
    borderRadius: BorderRadius.circular(widget.radius),
    child: LinearProgressIndicator(
      key: widget.barKey,
      value: value,
      minHeight: widget.minHeight,
      color: widget.color,
      backgroundColor: widget.backgroundColor,
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (motionOff(context)) return _bar(widget.value);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: _scrolledTo ? widget.value : 0, end: widget.value),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => _bar(value),
    );
  }
}
