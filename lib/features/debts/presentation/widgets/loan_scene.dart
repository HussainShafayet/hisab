import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/form_preview.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/core/widgets/motion.dart';

/// The top of the loan form: me on one side, the person on the other, and the
/// money between us with an arrow the way it goes. It turns round when the
/// kind of loan changes, so "gave" and "took" cannot be mixed up.
class LoanScene extends StatelessWidget {
  const LoanScene({
    required this.person,
    required this.amount,
    required this.lent,
    required this.color,
    super.key,
  });

  /// Empty until a name is typed.
  final String person;

  /// In poisha; null while nothing valid is typed.
  final int? amount;
  final bool lent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final time = motionOff(context) ? Duration.zero : Motion.normal;
    final name = person.trim();
    final money = amount ?? 0;

    Widget side(Widget face, Color ground, String label) => Expanded(
      flex: 3,
      child: Column(
        children: [
          GlossBadge(radius: 26, color: ground, child: face),
          const SizedBox(height: 8),
          // Shrinks a little before it is cut.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge,
              ),
            ),
          ),
        ],
      ),
    );

    return FormPreview(
      color: color,
      child: Semantics(
        container: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            side(const Icon(Icons.person, size: 28), scheme.primary, tr('You')),
            Expanded(
              flex: 4,
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedDefaultTextStyle(
                      duration: time,
                      style: theme.textTheme.titleMedium!.tabular.copyWith(
                        fontWeight: FontWeight.w700,
                        color: money > 0
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant,
                      ),
                      child: Text(
                        formatPoisha(money),
                        key: const ValueKey('loan-scene-amount'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: AnimatedContainer(
                          duration: time,
                          height: 3,
                          decoration: BoxDecoration(
                            color: money > 0 ? color : scheme.outlineVariant,
                            borderRadius: Corners.tiny,
                          ),
                        ),
                      ),
                      // Half a turn when the money goes the other way.
                      AnimatedRotation(
                        turns: lent ? 0 : 0.5,
                        duration: time,
                        child: Icon(
                          Icons.arrow_circle_right,
                          color: money > 0 ? color : scheme.outline,
                          semanticLabel: lent
                              ? tr('I gave money')
                              : tr('I took money'),
                        ),
                      ),
                      Expanded(
                        child: AnimatedContainer(
                          duration: time,
                          height: 3,
                          decoration: BoxDecoration(
                            color: money > 0 ? color : scheme.outlineVariant,
                            borderRadius: Corners.tiny,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            side(
              name.isEmpty
                  ? const Icon(Icons.question_mark, size: 24)
                  : Text(
                      name.characters.first.toUpperCase(),
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
              name.isEmpty ? scheme.outline : color,
              name.isEmpty ? tr('Who?') : name,
            ),
          ],
        ),
      ),
    );
  }
}
