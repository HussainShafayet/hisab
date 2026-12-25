import 'package:flutter/material.dart';
import 'package:hishab/core/widgets/motion.dart';

/// A ring around [child] that fills clockwise to [value], and moves on when the
/// value changes: how much of a loan is paid, how much of a goal is saved. It
/// is only a picture; the figures are in words beside it.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    required this.value,
    required this.color,
    required this.child,
    this.stroke = 4,
    this.gap = 3,
    super.key,
  });

  /// 0 (empty) to 1 (full).
  final double value;
  final Color color;
  final Widget child;

  /// How thick the ring is, and how far it stays from [child].
  final double stroke;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Stack(
      children: [
        Padding(padding: EdgeInsets.all(stroke + gap), child: child),
        Positioned.fill(
          child: ExcludeSemantics(
            child: Padding(
              // Half of the line is drawn outside of its box.
              padding: EdgeInsets.all(stroke / 2),
              child: AnimatedFraction(
                value: value.clamp(0.0, 1.0),
                builder: (context, shown) => CircularProgressIndicator(
                  value: shown,
                  strokeWidth: stroke,
                  // A round end would show as a dot when nothing is done yet.
                  strokeCap: shown > 0 ? StrokeCap.round : StrokeCap.butt,
                  color: color,
                  backgroundColor: track,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
