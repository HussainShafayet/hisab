import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hishab/core/widgets/motion.dart';

/// [child] on the teal of a top card, with a soft coin drawn behind it: a ring
/// and a disc in the top corner, and a fainter one at the bottom. All in white
/// and faint, as a coloured dot would read as a point of the card's chart.
///
/// It grows and fades in once when the card first shows; afterwards it is a
/// still picture (cached, not repainted), so it costs nothing while you scroll.
/// With animations off it is simply there.
///
/// The parent clips it to the card's rounded corners.
class HeroCoins extends StatelessWidget {
  const HeroCoins({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final coins = ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: motionOff(context)
              ? const CustomPaint(painter: _CoinPainter(1))
              : TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) =>
                      CustomPaint(painter: _CoinPainter(t)),
                ),
        ),
      ),
    );
    return Stack(
      children: [
        Positioned.fill(child: coins),
        child,
      ],
    );
  }
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter(this.t);

  /// 0 (nothing) to 1 (all there).
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || size.isEmpty) return;
    // Everything is sized from the short side, so a tall card and a wide one
    // look alike.
    final u = math.min(size.shortestSide, 200.0);
    final grow = 0.7 + 0.3 * t;
    final corner = Offset(size.width - u * 0.10, u * 0.06);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.07
      ..color = Colors.white.withValues(alpha: 0.09 * t);
    final disc = Paint()..color = Colors.white.withValues(alpha: 0.06 * t);
    canvas.drawCircle(corner, u * 0.55 * grow, ring);
    canvas.drawCircle(corner, u * 0.43 * grow, disc);

    // A second, fainter coin peeking in at the bottom.
    canvas.drawCircle(
      Offset(size.width * 0.14, size.height + u * 0.04),
      u * 0.34 * grow,
      Paint()..color = Colors.white.withValues(alpha: 0.05 * t),
    );
  }

  @override
  bool shouldRepaint(_CoinPainter oldDelegate) => oldDelegate.t != t;
}
