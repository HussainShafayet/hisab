import 'package:flutter/material.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/motion.dart';

/// Between the account card and the category on the entry form: a line with an
/// arrow the way the money goes, down out of the account for an expense and up
/// into it for an income, and a few words that say what the category is.
class MoneyPath extends StatelessWidget {
  const MoneyPath({
    required this.text,
    required this.up,
    required this.color,
    required this.moving,
    required this.asking,
    this.joined = true,
    super.key,
  });

  final String text;

  /// Whether the money goes up, into the account.
  final bool up;
  final Color color;

  /// An amount is written, so the path takes its [color].
  final bool moving;

  /// The words are a question that waits for an answer.
  final bool asking;

  /// The account card is right above. Without it only the words show.
  final bool joined;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final line = moving ? color : scheme.outline;
    final time = motionOff(context) ? Duration.zero : Motion.normal;
    final words = Text(
      text,
      style: asking
          ? theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)
          : theme.textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
    );
    if (!joined) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: words,
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Stack(
        children: [
          PositionedDirectional(
            start: 31,
            top: 0,
            bottom: 0,
            width: 2,
            child: AnimatedContainer(duration: time, color: line),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 20, end: 4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: time,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.surface,
                      border: Border.all(color: line, width: 2),
                    ),
                    child: Icon(
                      up ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14,
                      color: moving ? color : scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: words),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
