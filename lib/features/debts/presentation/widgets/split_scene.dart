import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/form_preview.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/features/debts/presentation/widgets/person_avatar.dart';

/// The top of "Split a bill": everyone at the table, me first, each with their
/// part of the bill under their face.
class SplitScene extends StatelessWidget {
  const SplitScene({required this.mine, required this.friends, super.key});

  /// My part in poisha; null while the bill is empty.
  final int? mine;
  final List<({String name, int amount})> friends;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget face(
      Widget child,
      Color color,
      String label,
      String amount, {
      Widget? avatar,
    }) => SizedBox(
      width: MediaQuery.textScalerOf(context).scale(72).clamp(72, 104),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          avatar ?? GlossBadge(radius: 22, color: color, child: child),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium,
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: theme.textTheme.labelLarge?.tabular.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    return FormPreview(
      color: scheme.primary,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 12,
        children: [
          face(
            const Icon(Icons.person),
            scheme.primary,
            tr('You'),
            formatPoisha(mine ?? 0),
          ),
          for (final friend in friends)
            face(
              const SizedBox.shrink(),
              scheme.tertiary,
              friend.name,
              formatPoisha(friend.amount),
              avatar: PersonAvatar(friend.name, radius: 22),
            ),
          if (friends.isEmpty)
            face(
              const Icon(Icons.person_add_alt),
              scheme.outline,
              tr('Who?'),
              formatPoisha(0),
            ),
        ],
      ),
    );
  }
}
