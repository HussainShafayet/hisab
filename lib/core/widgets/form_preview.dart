import 'package:flutter/material.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/motion.dart';

/// The ground at the top of a form where what is typed takes shape: a card
/// with a breath of [color], which changes with the choices below it.
class FormPreview extends StatelessWidget {
  const FormPreview({required this.color, required this.child, super.key});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Color over(double alpha) => Color.alphaBlend(
      color.withValues(alpha: alpha),
      scheme.surfaceContainerLow,
    );
    return AnimatedContainer(
      duration: motionOff(context) ? Duration.zero : Motion.normal,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: Corners.hero,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [over(0.22), over(0.07)],
        ),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: child,
    );
  }
}
