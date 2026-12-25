import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/form_preview.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:intl/intl.dart';

/// The top of the recurring form: what comes, how much, and the next days it
/// comes on as leaves of a calendar.
class RecurringScene extends StatelessWidget {
  const RecurringScene({
    required this.title,
    required this.amount,
    required this.days,
    required this.color,
    required this.onColor,
    super.key,
  });

  /// Empty until it is typed.
  final String title;

  /// As it is shown, covered or not.
  final String amount;

  /// The next days, soonest first. Fewer when the rule ends before.
  final List<DateTime> days;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = title.trim();
    Widget leaf(DateTime day, {required bool first}) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.small,
        border: Border.all(color: first ? color : scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: first ? color : scheme.surfaceContainerHighest,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                DateFormat('MMM').format(day),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: first ? onColor : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                DateFormat('d').format(day),
                style: theme.textTheme.titleLarge?.tabular.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return FormPreview(
      color: color,
      child: Column(
        children: [
          Row(
            children: [
              GlossBadge(color: color, child: const Icon(Icons.autorenew)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? tr('What comes again?') : name,
                      key: const ValueKey('recurring-scene-title'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: name.isEmpty ? scheme.onSurfaceVariant : null,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        amount,
                        style: theme.textTheme.titleLarge?.tabular.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (days.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                for (final (i, day) in days.indexed) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  Expanded(child: leaf(day, first: i == 0)),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
