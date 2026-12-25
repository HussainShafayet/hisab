import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/card_art.dart';
import 'package:hishab/core/widgets/hero_panel.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/features/reports/domain/comparison.dart';
import 'package:hishab/features/reports/domain/period_totals.dart';
import 'package:hishab/features/reports/presentation/report_links.dart';
import 'package:hishab/features/reports/presentation/widgets/comparison_line.dart';
import 'package:hishab/features/reports/presentation/widgets/report_card_title.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/hidden_income.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/providers/transactions_providers.dart';
import 'package:intl/intl.dart';

/// Income, expense and balance of the period, with how each changed since the
/// period before.
class ReportSummaryCard extends ConsumerWidget {
  const ReportSummaryCard({
    required this.totals,
    required this.previousTotals,
    required this.previousLabel,
    this.days = 0,
    this.range,
    super.key,
  });

  /// The period, so a tap on Income or Expense can list its entries.
  final DateRange? range;

  /// How many days the period has, for the daily average. 0 leaves it out.
  final int days;

  final PeriodTotals totals;
  final PeriodTotals previousTotals;

  /// Names the period before, e.g. "September 2026".
  final String previousLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomeHidden = ref.watch(incomeHiddenProvider);
    final extras = ref.watch(featureOnProvider(AppFeature.reportsExtras));
    final theme = Theme.of(context);

    return Column(
      key: const ValueKey('report-summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // What was kept, what came and went, and each day's spending.
        HeroPanel(
          art: CardArt.lens,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            totals.net < 0 && !incomeHidden
                                ? tr('Overspent')
                                : tr('Kept'),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: heroSoft,
                            ),
                          ),
                          if (incomeHidden)
                            const HiddenIncome(
                              style: TextStyle(color: Colors.white),
                            )
                          else
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: AnimatedAmount(
                                poisha: totals.net,
                                textKey: const ValueKey('figure-kept'),
                                style: theme.textTheme.headlineMedium?.tabular
                                    .copyWith(
                                      color: totals.net < 0
                                          ? heroLow
                                          : Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // "40% of income" beside the expense would give the income
                  // away.
                  if (totals.income > 0 && !incomeHidden && extras) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 2,
                      child: HeroChip(
                        Text(
                          totals.net >= 0
                              ? tr('{percent}% of income', {
                                  'percent': totals.net * 100 ~/ totals.income,
                                })
                              : tr('Spent {percent}% more than income', {
                                  'percent': -totals.net * 100 ~/ totals.income,
                                }),
                          key: const ValueKey('savings-rate'),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: Palette.onPill,
                          ),
                        ),
                        background: totals.net >= 0 ? heroAmber : heroExpense,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: HeroTile(
                        key: const ValueKey('figure-Income'),
                        onTap: range == null || incomeHidden
                            ? null
                            : () => ReportLinks.type(
                                context,
                                title: tr('Income'),
                                type: TransactionType.income,
                                range: range!,
                              ),
                        label: tr('Income'),
                        value: incomeHidden
                            ? HiddenIncome(
                                spent: spentShare(
                                  income: totals.income,
                                  expense: totals.expense,
                                ),
                                style: const TextStyle(color: Colors.white),
                              )
                            : HeroFigure(
                                formatPoisha(totals.income),
                                color: heroIncome,
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: HeroTile(
                        key: const ValueKey('figure-Expense'),
                        onTap: range == null
                            ? null
                            : () => ReportLinks.type(
                                context,
                                title: tr('Expense'),
                                type: TransactionType.expense,
                                range: range!,
                              ),
                        label: tr('Expense'),
                        value: HeroFigure(
                          formatPoisha(totals.expense),
                          color: heroExpense,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (range != null) _DailyBars(range: range!),
            ],
          ),
        ),
        Card(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // With nothing in the period before, there is nothing to compare.
                if (previousTotals.income != 0 ||
                    previousTotals.expense != 0) ...[
                  ReportCardTitle(
                    tr('Compared with {period}', {'period': previousLabel}),
                  ),
                  const SizedBox(height: 8),
                  ComparisonLine(
                    key: const ValueKey('compare-income'),
                    label: tr('Income'),
                    comparison: Comparison(
                      current: totals.income,
                      previous: previousTotals.income,
                    ),
                    higherIsBetter: true,
                  ),
                  const SizedBox(height: 4),
                  ComparisonLine(
                    key: const ValueKey('compare-expense'),
                    label: tr('Expense'),
                    comparison: Comparison(
                      current: totals.expense,
                      previous: previousTotals.expense,
                    ),
                    higherIsBetter: false,
                  ),
                ],
                if (days > 0 && totals.expense > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    tr('Average spending {amount} a day', {
                      'amount': formatPoisha(totals.expense ~/ days),
                    }),
                    key: const ValueKey('daily-average'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  tr('Transfers and balance corrections are not counted.'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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

/// What each day of the period cost, as bars, the dearest day in amber. Only
/// for a period short enough to tell the days apart.
class _DailyBars extends ConsumerWidget {
  const _DailyBars({required this.range});

  final DateRange range;

  static const _mostDays = 62;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watchNow();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final end = range.end.isAfter(tomorrow) ? tomorrow : range.end;
    final count = daysBetween(range.start, end);
    if (count < 2 || count > _mostDays) return const SizedBox.shrink();
    final items = ref.watch(transactionsInRangeProvider(range)).value;
    if (items == null) return const SizedBox.shrink();
    final days = List.filled(count, 0);
    for (final item in items) {
      if (item.isAdjustment || item.type != TransactionType.expense) continue;
      final index = daysBetween(range.start, item.date.toLocal());
      if (index >= 0 && index < count) days[index] += item.amount;
    }
    var top = 0;
    for (var i = 1; i < count; i++) {
      if (days[i] > days[top]) top = i;
    }
    if (days[top] == 0) return const SizedBox.shrink();
    String day(int index) => localizeDigits(
      DateFormat('d MMM').format(
        DateTime(range.start.year, range.start.month, range.start.day + index),
      ),
    );
    final small = theme.textTheme.labelSmall?.copyWith(color: heroSoft);
    final biggest = '${day(top)}: ${formatPoisha(days[top])}';
    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 4, right: 4),
      child: Semantics(
        key: const ValueKey('report-days'),
        label: tr('Spending of each day, the most on {day}', {'day': biggest}),
        excludeSemantics: true,
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: AnimatedFraction(
                        value: days[i] / days[top],
                        // Later days a little later, so the bars rise in a
                        // wave from the left.
                        duration: Duration(milliseconds: 400 + 15 * i),
                        builder: (context, share) => Container(
                          key: ValueKey('report-day-$i'),
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          height: math.max(2, 52 * share),
                          decoration: BoxDecoration(
                            color: i == top ? heroAmber : Palette.heroMint,
                            borderRadius: Corners.tiny,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text(day(0), style: small, maxLines: 1)),
                Expanded(
                  flex: 2,
                  child: Text(
                    biggest,
                    style: small,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: Text(
                    day(count - 1),
                    style: small,
                    maxLines: 1,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
