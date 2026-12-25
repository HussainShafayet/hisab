import 'package:flutter/material.dart';

/// What shows behind a list row while it is swiped: a color and the icon of
/// what the swipe does.
class SwipeBackground extends StatelessWidget {
  const SwipeBackground({
    required this.color,
    required this.iconColor,
    required this.icon,
    required this.alignment,
    super.key,
  });

  final Color color;
  final Color iconColor;
  final IconData icon;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Icon(icon, color: iconColor),
    );
  }
}

/// The [SwipeBackground] of a row that is deleted by swiping it to the left.
class DeleteBackground extends StatelessWidget {
  const DeleteBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SwipeBackground(
      color: scheme.errorContainer,
      iconColor: scheme.error,
      icon: Icons.delete_outline,
      alignment: Alignment.centerRight,
    );
  }
}
