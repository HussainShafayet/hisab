import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/form_preview.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/core/widgets/progress_ring.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_icons.dart';

/// The top of the goal form: the thing being saved for, in the ring that will
/// fill up, with its name and the target.
class GoalScene extends StatelessWidget {
  const GoalScene({
    required this.name,
    required this.target,
    required this.icon,
    required this.saved,
    super.key,
  });

  /// Empty until it is typed.
  final String name;

  /// In poisha; null while nothing valid is typed.
  final int? target;
  final String icon;

  /// What is put aside already, in poisha: zero for a new goal.
  final int saved;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = name.trim();
    final money = target ?? 0;
    return FormPreview(
      color: scheme.primary,
      child: Row(
        children: [
          ProgressRing(
            value: money <= 0 ? 0 : saved / money,
            color: scheme.primary,
            stroke: 5,
            child: GlossBadge(
              color: scheme.primary,
              radius: 28,
              child: Icon(goalIconData(icon), size: 30),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isEmpty ? tr('Your goal') : title,
                  key: const ValueKey('goal-scene-name'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: title.isEmpty ? scheme.onSurfaceVariant : null,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatPoisha(money),
                    style: theme.textTheme.headlineSmall?.tabular.copyWith(
                      fontWeight: FontWeight.w700,
                      color: money > 0 ? null : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
