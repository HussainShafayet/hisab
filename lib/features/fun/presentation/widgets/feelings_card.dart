import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/feeling_summary.dart';
import 'package:hishab/features/transactions/domain/transaction_filter.dart';
import 'package:hishab/features/transactions/presentation/open_entries.dart';
import 'package:hishab/features/transactions/presentation/providers/feeling_providers.dart';

/// On Home: how this month's spending felt, from the expenses marked Needed,
/// Wanted or Regret, and what Takka thinks of it. Not shown until something
/// is marked this month. A tap on one of the three opens its entries.
class FeelingsCard extends ConsumerWidget {
  const FeelingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(feelingSummaryProvider).value;
    if (summary == null || summary.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = context.financeColors;
    final today = ref.watchNow();
    final since = summary.daysSinceRegret(today);

    Widget legend(Feeling feeling, Color color, String label, int amount) =>
        Expanded(
          child: InkWell(
            key: ValueKey('felt-${feeling.name}'),
            borderRadius: Corners.small,
            onTap: amount == 0
                ? null
                : () => openEntries(
                    context,
                    title: label,
                    filter: TransactionFilter(
                      feeling: feeling,
                      range: monthRange(today),
                    ),
                  ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: theme.textTheme.labelSmall),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatPoisha(amount),
                            style: theme.textTheme.bodyMedium?.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    final needColor = theme.colorScheme.primary;
    final wantColor = theme.colorScheme.tertiary;
    final regretColor = colors.expense;
    Widget part(Color color, int amount) => amount == 0
        ? const SizedBox.shrink()
        : Expanded(
            flex: amount,
            child: ColoredBox(color: color, child: const SizedBox(height: 12)),
          );

    return Card(
      key: const ValueKey('feelings-card'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('How it felt'), style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: Corners.tiny,
              child: Row(
                children: [
                  part(needColor, summary.need),
                  part(wantColor, summary.want),
                  part(regretColor, summary.regret),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                legend(Feeling.need, needColor, tr('Needed'), summary.need),
                legend(Feeling.want, wantColor, tr('Wanted'), summary.want),
                legend(
                  Feeling.regret,
                  regretColor,
                  tr('Regret'),
                  summary.regret,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              regretLine(summary, formatPoisha(summary.regret)),
              key: const ValueKey('regret-line'),
              style: theme.textTheme.bodyMedium,
            ),
            if (since != null && since > 0)
              Text(
                tr('{n} days since your last regret.', {'n': since}),
                key: const ValueKey('regret-since'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
