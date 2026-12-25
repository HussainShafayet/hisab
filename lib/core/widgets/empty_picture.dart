import 'package:flutter/material.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/features/fun/domain/takka_mood.dart';
import 'package:hishab/features/fun/presentation/widgets/takka.dart';

/// The picture of a page with nothing on it yet: what the page is for, large,
/// on a soft hill with a few coins, and Takka asleep beside it ([withTakka],
/// while Fun mode is on). Not read out: the words under it say it all.
class EmptyPicture extends StatelessWidget {
  const EmptyPicture({
    required this.icon,
    required this.tone,
    required this.withTakka,
    super.key,
  });

  final IconData icon;
  final BadgeTone tone;
  final bool withTakka;

  @override
  Widget build(BuildContext context) {
    final ground = Color.lerp(
      tone.color,
      Theme.of(context).colorScheme.surface,
      0.78,
    )!;
    return ExcludeSemantics(
      child: SizedBox(
        width: 208,
        height: 140,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _ScenePainter(ground, tone.color)),
            ),
            Positioned(
              left: 62,
              top: 14,
              child: FadeSlideIn(
                child: Transform.rotate(
                  angle: -0.10,
                  child: GlossBadge(
                    color: tone.color,
                    radius: 42,
                    square: true,
                    ink: Colors.white,
                    child: Icon(icon),
                  ),
                ),
              ),
            ),
            if (withTakka)
              const Positioned(
                left: 132,
                top: 76,
                child: Takka(mood: TakkaMood.sleepy, size: 52),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.ground, this.tone);

  final Color ground;
  final Color tone;

  @override
  void paint(Canvas canvas, Size size) {
    final soft = Paint()..color = ground;
    canvas
      ..drawCircle(Offset(size.width / 2, 62), 60, soft)
      ..drawOval(Rect.fromLTRB(8, 104, size.width - 8, 136), soft);
    void coin(double x, double y, double r) => canvas
      ..drawCircle(Offset(x, y), r, Paint()..color = Palette.gold)
      ..drawCircle(
        Offset(x, y),
        r * 0.62,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.16
          ..color = Palette.badgeGold.withValues(alpha: 0.6),
      );
    coin(34, 112, 9);
    coin(50, 117, 7);
    coin(178, 34, 6);
    void spark(double x, double y, double r) => canvas.drawPath(
      Path()
        ..moveTo(x, y - r)
        ..quadraticBezierTo(x, y, x + r, y)
        ..quadraticBezierTo(x, y, x, y + r)
        ..quadraticBezierTo(x, y, x - r, y)
        ..quadraticBezierTo(x, y, x, y - r),
      Paint()..color = tone.withValues(alpha: 0.55),
    );
    spark(30, 40, 8);
    spark(46, 18, 5);
    spark(188, 70, 6);
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.ground != ground || old.tone != tone;
}
