import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/amount_shift.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/transactions/domain/category_standing.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// Below the name of a category, in the same card: what it holds this month
/// (with this entry added once an amount is typed) and what is left of the
/// budget that covers it. The numbers and the bar follow the typing.
class CategoryStandingNote extends StatelessWidget {
  const CategoryStandingNote({
    required this.line,
    required this.categoryName,
    required this.type,
    required this.when,
    super.key,
  });

  final StandingLine line;
  final String categoryName;
  final TransactionType type;

  /// "this month", or the name of another month.
  final String when;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final params = {
      'name': categoryLabel(categoryName),
      'when': when,
      'now': formatPoisha(line.now),
      'after': formatPoisha(line.after),
    };
    final spent = type == TransactionType.expense;
    final money = line.hasEntry
        ? (spent
              ? tr('Spent on {name} {when}: {now}, {after} after this', params)
              : tr(
                  'Received in {name} {when}: {now}, {after} after this',
                  params,
                ))
        : (spent
              ? tr('Spent on {name} {when}: {now}', params)
              : tr('Received in {name} {when}: {now}', params));

    final left = line.budgetLeft;
    final leftAfter = line.budgetLeftAfter;
    String? budget;
    var over = false;
    if (left != null && leftAfter != null) {
      final budgetParams = {
        'name': categoryLabel(line.budgetName ?? categoryName),
        'left': formatPoisha(left),
        'after': formatPoisha(leftAfter),
        'over': formatPoisha(-(line.hasEntry ? leftAfter : left)),
      };
      if (line.hasEntry) {
        over = leftAfter < 0;
        budget = over
            ? tr('Budget for {name}: over by {over} after this', budgetParams)
            : tr(
                'Budget for {name}: {left} left, {after} after this',
                budgetParams,
              );
      } else {
        over = left < 0;
        budget = over
            ? tr('Budget for {name}: over by {over}', budgetParams)
            : tr('Budget for {name}: {left} left', budgetParams);
      }
    }

    final scheme = theme.colorScheme;
    final fill = line.fill;
    // As large as on the account card, for the two are read together.
    final strong = theme.textTheme.titleMedium?.tabular.copyWith(
      fontWeight: FontWeight.w700,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: money,
            excludeSemantics: true,
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    spent
                        ? tr('Spent {when}', params)
                        : tr('Received {when}', params),
                    key: const ValueKey('standing-title'),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 5,
                  child: line.hasEntry
                      ? AmountShift(
                          before: line.now,
                          after: line.after,
                          beforeKey: const ValueKey('standing-now'),
                          afterKey: const ValueKey('standing-after'),
                          beforeStyle: theme.textTheme.bodyMedium?.tabular
                              .copyWith(color: scheme.onSurfaceVariant),
                          afterStyle: strong,
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            formatPoisha(line.now),
                            key: const ValueKey('standing-now'),
                            style: strong,
                          ),
                        ),
                ),
              ],
            ),
          ),
          if (fill != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ShiftBar(
                key: const ValueKey('standing-bar'),
                before: fill.before,
                after: fill.after,
                color: fill.before > 1 ? colors.expense : scheme.primary,
                addedColor: over
                    ? colors.expense
                    : scheme.primary.withValues(alpha: 0.45),
                trackColor: scheme.surfaceContainerHighest,
              ),
            ),
          if (budget != null)
            Text(
              budget,
              key: const ValueKey('standing-budget'),
              style: muted?.copyWith(
                color: over ? colors.expense : null,
                fontWeight: over ? FontWeight.w600 : null,
              ),
            ),
        ],
      ),
    );
  }
}
