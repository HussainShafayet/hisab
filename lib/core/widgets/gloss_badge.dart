import 'package:flutter/material.dart';

/// The ground of a badge in [color]: lighter at the top left, deeper at the
/// bottom right.
LinearGradient glossOf(Color color) => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color.lerp(color, Colors.white, 0.16)!,
    color,
    Color.lerp(color, Colors.black, 0.22)!,
  ],
  stops: const [0, 0.45, 1],
);

/// A round (or [square]) badge that looks like a little button: a gradient, a
/// shine across its top and a soft shadow in its own color. For the icons that
/// lead a row.
class GlossBadge extends StatelessWidget {
  const GlossBadge({
    required this.color,
    required this.child,
    this.radius = 20,
    this.square = false,
    this.ink,
    super.key,
  });

  final Color color;

  /// An icon or a letter.
  final Widget child;
  final double radius;
  final bool square;

  /// The color of the icon; white or black, whichever is clear, when left out.
  final Color? ink;

  /// White on a dark badge, black on a light one.
  static Color inkOn(Color color) =>
      ThemeData.estimateBrightnessForColor(color) == Brightness.dark
      ? Colors.white
      : Colors.black87;

  @override
  Widget build(BuildContext context) {
    final side = radius * 2;
    final corners = BorderRadius.circular(square ? radius * 0.65 : radius);
    final onIt = ink ?? inkOn(color);
    return Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        borderRadius: corners,
        gradient: glossOf(color),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: radius * 0.4,
            offset: Offset(0, radius * 0.12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: CustomPaint(
          painter: const _ShinePainter(),
          child: Center(
            child: IconTheme.merge(
              data: IconThemeData(color: onIt, size: radius * 1.1),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: onIt,
                  fontSize: radius * 0.85,
                  fontWeight: FontWeight.w700,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Light falling on the top left of a badge.
class _ShinePainter extends CustomPainter {
  const _ShinePainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawCircle(
    Offset(size.width * 0.18, -size.height * 0.12),
    size.width * 0.72,
    Paint()..color = Colors.white.withValues(alpha: 0.13),
  );

  @override
  bool shouldRepaint(_ShinePainter old) => false;
}
