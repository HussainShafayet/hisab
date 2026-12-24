import 'package:flutter/material.dart';

/// The colors an [IconBadge] can have, each with a lighter one for the dark
/// theme. They only tell groups apart; no meaning hangs on them, as the words
/// beside the badge say it all.
enum BadgeTone {
  teal(Color(0xFF00695C), Color(0xFF80CBC4)),
  orange(Color(0xFFBF4400), Color(0xFFFFB74D)),
  blue(Color(0xFF1565C0), Color(0xFF90CAF9)),
  green(Color(0xFF2E7D32), Color(0xFFA5D6A7)),
  purple(Color(0xFF7B1FA2), Color(0xFFCE93D8)),
  slate(Color(0xFF455A64), Color(0xFFB0BEC5));

  const BadgeTone(this.onLight, this.onDark);

  final Color onLight;
  final Color onDark;

  Color of(ThemeData theme) =>
      theme.brightness == Brightness.dark ? onDark : onLight;

  /// The faint ground behind the icon, laid over what is under the badge.
  Color groundOf(ThemeData theme) => of(theme).withValues(alpha: 0.15);
}

/// An icon on a soft rounded square of its own color, to lead a row.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {required this.tone, super.key});

  final IconData icon;
  final BadgeTone tone;

  /// The side of the square.
  static const size = 40.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.groundOf(theme),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 22, color: tone.of(theme)),
    );
  }
}
