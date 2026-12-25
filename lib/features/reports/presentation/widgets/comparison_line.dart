import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/reports/domain/comparison.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';

/// "Expense  ↓ 12% · ৳350.00": whether a figure went up or down, in green
/// when that is good news and red when it is bad.
class ComparisonLine extends ConsumerWidget {
  const ComparisonLine({
    required this.label,
    required this.comparison,
    required this.higherIsBetter,
    super.key,
  });

  final String label;
  final Comparison comparison;

  /// True for income, false for expense.
  final bool higherIsBetter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomeHidden = higherIsBetter && ref.watch(incomeHiddenProvider);
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final direction = comparison.direction;

    final isGood = (direction == ChangeDirection.up) == higherIsBetter;
    final color = switch (direction) {
      ChangeDirection.up ||
      ChangeDirection.down => isGood ? colors.income : colors.expense,
      _ => theme.colorScheme.onSurfaceVariant,
    };

    final String text;
    if (direction == ChangeDirection.none) {
      text = tr('Nothing in either period');
    } else if (direction == ChangeDirection.same) {
      text = tr('No change');
    } else if (comparison.previous == 0) {
      text = tr('New, nothing before');
    } else {
      text = incomeHidden
          ? localizeDigits('${comparison.percent!.abs()}%')
          : '${localizeDigits('${comparison.percent!.abs()}%')} · '
                '${formatPoisha(comparison.difference.abs())}';
    }

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: theme.textTheme.bodyMedium),
        ),
        // A long amount shrinks to fit instead of running off a small phone.
        Expanded(
          flex: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (direction == ChangeDirection.up)
                  Icon(Icons.arrow_upward, size: 16, color: color)
                else if (direction == ChangeDirection.down)
                  Icon(Icons.arrow_downward, size: 16, color: color),
                const SizedBox(width: 4),
                Text(
                  text,
                  style: theme.textTheme.bodyMedium?.tabular.copyWith(
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
