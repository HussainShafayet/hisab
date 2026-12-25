import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/widgets/growing_bar.dart';
import 'package:hishab/features/budget/domain/budget_progress.dart';

/// The color for a budget: the theme color while it is fine, orange from 80%
/// and red once the limit is reached.
Color budgetLevelColor(BuildContext context, BudgetLevel level) {
  final colors = context.financeColors;
  return switch (level) {
    BudgetLevel.ok => Theme.of(context).colorScheme.primary,
    BudgetLevel.warning => colors.warning,
    BudgetLevel.over => colors.expense,
  };
}

class BudgetProgressBar extends StatelessWidget {
  const BudgetProgressBar({required this.progress, this.today, super.key});

  final BudgetProgress progress;

  /// Where today stands in the month, 0 to 1, marked on the bar. A bar that is
  /// past the mark is spent faster than the days go. Null for no mark.
  final double? today;

  @override
  Widget build(BuildContext context) {
    final today = this.today;
    final used = tr('{percent}% of the budget used', {
      'percent': progress.percent,
    });
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: today == null
          ? used
          : '$used, ${tr('{percent}% of the month gone', {'percent': (today * 100).round()})}',
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          GrowingBar(
            value: progress.fraction,
            minHeight: 8,
            color: budgetLevelColor(context, progress.level),
            backgroundColor: scheme.surfaceContainerHighest,
          ),
          if (today != null)
            Positioned(
              top: -4,
              bottom: -4,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment(today * 2 - 1, 0),
                // The edge keeps the mark apart from a bar of any color.
                child: Container(
                  key: const ValueKey('today-mark'),
                  width: 5,
                  decoration: BoxDecoration(
                    color: scheme.onSurface,
                    border: Border.symmetric(
                      vertical: BorderSide(color: scheme.surfaceContainerLow),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
