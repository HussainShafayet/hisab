import 'package:flutter/material.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';

/// The colors an [IconBadge] can have, the same in both themes, as the icon on
/// them is white. They only tell groups apart; no meaning hangs on them, as the
/// words beside the badge say it all.
enum BadgeTone {
  teal(Palette.teal),
  orange(Palette.badgeOrange),
  blue(Palette.badgeBlue),
  green(Palette.badgeGreen),
  purple(Palette.badgePurple),
  gold(Palette.badgeGold),
  red(Palette.badgeRed),
  slate(Palette.badgeSlate);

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
