import 'package:flutter/material.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/motion.dart';

/// Under the amount of a small form: what comes of it, in one sentence that
/// changes with every digit. Takes no room while [text] is null.
class ResultLine extends StatelessWidget {
  const ResultLine(this.text, {this.textKey, super.key});

  final String? text;
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final words = text;
    final line = words == null
        ? const SizedBox(width: double.infinity)
        : Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: Corners.small,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.arrow_forward,
                  size: 16,
                  color: scheme.onSecondaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    words,
                    key: textKey ?? const ValueKey('result-line'),
                    style: theme.textTheme.bodyMedium?.tabular.copyWith(
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          );
    // Without motion there is nothing to animate: a size that changes in no
    // time at all asks for a new layout while it is laid out.
    if (motionOff(context)) return line;
    return AnimatedSize(
      duration: Motion.quick,
      alignment: Alignment.topCenter,
      child: line,
    );
  }
}
