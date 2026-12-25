import 'package:flutter/material.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';

/// The colors an [IconBadge] can have, the same in both themes, as the icon on
/// them is white. They only tell groups apart; no meaning hangs on them, as the
/// words beside the badge say it all.
enum BadgeTone {
  teal(Color(0xFF00796B)),
  orange(Color(0xFFD84E0B)),
  blue(Color(0xFF1976D2)),
  green(Color(0xFF388E3C)),
  purple(Color(0xFF8E24AA)),
  gold(Color(0xFFB26A00)),
  red(Color(0xFFC62828)),
  slate(Color(0xFF546E7A));

  const BadgeTone(this.color);

  final Color color;
}

/// An icon in white on a glossy rounded square of its color, to lead a row.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {required this.tone, super.key});

  final IconData icon;
  final BadgeTone tone;

  /// The side of the square.
  static const size = 40.0;

  @override
  Widget build(BuildContext context) => GlossBadge(
    color: tone.color,
    radius: size / 2,
    square: true,
    ink: Colors.white,
    child: Icon(icon),
  );
}
