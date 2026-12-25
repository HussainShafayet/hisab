import 'package:flutter/material.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/features/debts/domain/person_face.dart';

/// Who a loan is with: the first letter of the name on a color of its own, the
/// same everywhere, or the icon of a bank, a card or a shop. With [lent] a
/// small arrow in the corner says which way the money went.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar(this.name, {this.radius = 20, this.lent, super.key});

  final String name;
  final double radius;

  /// True for money given, false for money taken, null for no arrow.
  final bool? lent;

  @override
  Widget build(BuildContext context) {
    final icon = switch (personKind(name)) {
      PersonKind.person => null,
      PersonKind.bank => Icons.account_balance,
      PersonKind.card => Icons.credit_card,
      PersonKind.shop => Icons.storefront,
    };
    const colors = Palette.people;
    final face = GlossBadge(
      radius: radius,
      color: colors[personColorIndex(name, colors.length)],
      child: icon != null
          ? Icon(icon)
          : Text(personLetter(name), textScaler: TextScaler.noScaling),
    );
    // The name stands beside it, so a screen reader has nothing to add.
    final lent = this.lent;
    if (lent == null) return ExcludeSemantics(child: face);
    final ground = lent
        ? context.financeColors.income
        : context.financeColors.expense;
    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          face,
          Positioned(
            right: -radius * 0.25,
            bottom: -radius * 0.25,
            child: Container(
              width: radius * 0.95,
              height: radius * 0.95,
              decoration: BoxDecoration(
                color: ground,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 2,
                ),
              ),
              child: Icon(
                lent ? Icons.call_made : Icons.call_received,
                size: radius * 0.6,
                color: GlossBadge.inkOn(ground),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
