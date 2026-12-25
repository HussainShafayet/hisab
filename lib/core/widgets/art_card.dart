import 'package:flutter/material.dart';
import 'package:hishab/core/widgets/icon_badge.dart';

/// A card with a picture: its ground runs into a hint of [tone], and [icon] is
/// drawn large and faint in the corner behind the words. For the card that sums
/// up a screen and for those that ask or tell something. The ground stays close
/// to a plain card's, so every text color of the theme reads on it.
class ArtCard extends StatelessWidget {
  const ArtCard({
    required this.icon,
    required this.child,
    this.tone = BadgeTone.teal,
    this.color,
    this.margin,
    this.shape,
    this.iconSize = 104,
    super.key,
  });

  final IconData icon;
  final Widget child;
  final BadgeTone tone;

  /// The ground; a plain card's when left out.
  final Color? color;
  final EdgeInsetsGeometry? margin;
  final ShapeBorder? shape;
  final double iconSize;

  /// The two ends of the ground, over [color].
  static List<Color> groundOf(ThemeData theme, BadgeTone tone, [Color? color]) {
    final ground = color ?? theme.colorScheme.surfaceContainerLow;
    return [ground, Color.lerp(ground, _tintOf(theme, tone), 0.12)!];
  }

  /// The tone, lighter in the dark theme so it still shows there.
  static Color _tintOf(ThemeData theme, BadgeTone tone) =>
      theme.brightness == Brightness.dark
      ? Color.lerp(tone.color, Colors.white, 0.35)!
      : tone.color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ground = groundOf(theme, tone, color);
    return Card(
      margin: margin,
      color: ground.first,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: ground,
          ),
        ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned(
              right: -iconSize * 0.14,
              bottom: -iconSize * 0.18,
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: -0.2,
                    child: Icon(
                      icon,
                      size: iconSize,
                      color: _tintOf(theme, tone).withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
