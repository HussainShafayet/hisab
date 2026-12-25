import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/motion.dart';

/// One arm of a [StreamRiver].
class RiverArm {
  const RiverArm({
    required this.amount,
    required this.color,
    required this.label,
    required this.mark,
    this.note,
  });

  final int amount;
  final Color color;
  final String label;

  /// The small badge the arm ends at.
  final Widget mark;

  /// At the end of the row, like "42%".
  final String? note;
}

/// Money as a river: one stream comes in on the left and splits into an arm
/// for each of [arms], as wide as its share of the whole, ending at its name.
/// The water runs in from the left once. For the dark top cards.
class StreamRiver extends StatelessWidget {
  const StreamRiver({required this.arms, super.key});

  final List<RiverArm> arms;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: Colors.white);
    final row = math.max(28.0, MediaQuery.textScalerOf(context).scale(16) + 8);
    return SizedBox(
      height: row * arms.length,
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: SizedBox.expand(
              child: AnimatedFraction(
                value: 1,
                duration: Motion.scene,
                builder: (context, drawn) => CustomPaint(
                  painter: RiverPainter(
                    amounts: [for (final arm in arms) arm.amount],
                    colors: [for (final arm in arms) arm.color],
                    drawn: drawn,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Column(
              children: [
                for (final arm in arms)
                  SizedBox(
                    height: row,
                    child: MergeSemantics(
                      child: Row(
                        children: [
                          arm.mark,
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              arm.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: style,
                            ),
                          ),
                          if (arm.note case final note?) ...[
                            const SizedBox(width: 8),
                            Text(note, style: style),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the water of a [StreamRiver]; [drawn] from 0 (dry) to 1 (all there).
class RiverPainter extends CustomPainter {
  const RiverPainter({
    required this.amounts,
    required this.colors,
    required this.drawn,
  });

  final List<int> amounts;
  final List<Color> colors;
  final double drawn;

  /// How thick each arm is in a river [height] high. Together they are the
  /// stream they come from; a tiny one is still a thread that can be seen.
  static List<double> widths(List<int> amounts, double height) {
    final total = amounts.fold(0, (sum, amount) => sum + amount);
    if (total <= 0) return List.filled(amounts.length, 0);
    final stream = math.min(height * 0.5, 52);
    return [for (final amount in amounts) math.max(2, stream * amount / total)];
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (drawn <= 0 || amounts.isEmpty) return;
    final thick = widths(amounts, size.height);
    final row = size.height / amounts.length;
    var from = (size.height - thick.reduce((a, b) => a + b)) / 2;
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width * drawn, size.height));
    final right = size.width - 4;
    for (var i = 0; i < amounts.length; i++) {
      // An arm never spills into its neighbour's row.
      final end = math.min(thick[i], row * 0.7);
      final to = row * (i + 0.5) - end / 2;
      final bend = right * 0.5;
      final arm = Path()
        ..moveTo(0, from)
        ..cubicTo(bend, from, bend, to, right, to)
        ..lineTo(right, to + end)
        ..cubicTo(bend, to + end, bend, from + thick[i], 0, from + thick[i])
        ..close();
      canvas.drawPath(
        arm,
        Paint()
          ..shader = LinearGradient(
            colors: [Palette.heroMint, colors[i]],
            stops: const [0.1, 0.8],
          ).createShader(Offset.zero & size),
      );
      from += thick[i];
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RiverPainter old) =>
      old.drawn != drawn || old.amounts != amounts || old.colors != colors;
}
