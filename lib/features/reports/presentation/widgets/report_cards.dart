import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/date_labels.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/percent.dart';
import 'package:hishab/core/widgets/card_art.dart';
import 'package:hishab/core/widgets/growing_bar.dart';
import 'package:hishab/core/widgets/hero_panel.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/features/reports/domain/account_total.dart';
import 'package:hishab/features/reports/domain/category_total.dart';
import 'package:hishab/features/reports/domain/comparison.dart';
import 'package:hishab/features/reports/domain/period_totals.dart';
import 'package:hishab/features/reports/domain/pie_slices.dart';
import 'package:hishab/features/reports/presentation/providers/reports_providers.dart';
import 'package:hishab/features/reports/presentation/report_links.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/hidden_income.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/providers/transactions_providers.dart';
import 'package:hishab/features/transactions/presentation/widgets/transaction_tile.dart';
import 'package:intl/intl.dart';

/// The heading of a report card.
class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.titleSmall);
}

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
                  _CardTitle(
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

/// Spending (or income) by category: the biggest first, each with a bar of its
/// share.
class CategoryPieCard extends ConsumerStatefulWidget {
  const CategoryPieCard({
    required this.categories,
    this.incomeCategories = const [],
    this.range,
    this.onSeeAll,
    super.key,
  });

  /// Shows the whole category tree.
  final VoidCallback? onSeeAll;

  /// The period, so a tap on a category can list its entries.
  final DateRange? range;

  /// Spending by category, biggest first.
  final List<CategoryTotal> categories;

  /// Income by category, biggest first.
  final List<CategoryTotal> incomeCategories;

  @override
  ConsumerState<CategoryPieCard> createState() => _CategoryPieCardState();
}

class _CategoryPieCardState extends ConsumerState<CategoryPieCard> {
  void _show({required bool income}) =>
      ref.read(reportShowsIncomeProvider.notifier).show(income: income);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final incomeHidden = ref.watch(incomeHiddenProvider);
    // Income by category is a Standard report; in Simple only the expenses.
    final extras = ref.watch(featureOnProvider(AppFeature.reportsExtras));
    final showIncome =
        ref.watch(reportShowsIncomeProvider) && !incomeHidden && extras;
    final slices = buildPieSlices(
      showIncome ? widget.incomeCategories : widget.categories,
    );
    final total = slices.fold(0, (sum, s) => sum + s.amount);
    final shares = percentShares([for (final s in slices) s.amount]);

    return Card(
      key: const ValueKey('category-pie'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _CardTitle(
                    showIncome
                        ? tr('Income by category')
                        : tr('Spending by category'),
                  ),
                ),
                if (widget.onSeeAll != null && slices.isNotEmpty)
                  TextButton(
                    key: const ValueKey('see-all-categories'),
                    onPressed: widget.onSeeAll,
                    child: Text(tr('See all')),
                  ),
              ],
            ),
            if (extras) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    key: const ValueKey('pie-expense'),
                    showCheckmark: false,
                    label: Text(tr('Expense')),
                    selected: !showIncome,
                    onSelected: (_) => _show(income: false),
                  ),
                  if (!incomeHidden)
                    ChoiceChip(
                      key: const ValueKey('pie-income'),
                      showCheckmark: false,
                      label: Text(tr('Income')),
                      selected: showIncome,
                      onSelected: (_) => _show(income: true),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            if (slices.isEmpty)
              Text(
                showIncome
                    ? tr('No income in this period.')
                    : tr('No expenses in this period.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else ...[
              Row(
                children: [
                  Text(
                    showIncome ? tr('Earned') : tr('Spent'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatPoisha(total),
                        key: const ValueKey('pie-total'),
                        style: theme.textTheme.titleMedium?.tabular.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final (index, slice) in slices.indexed)
                _LegendRow(
                  slice: slice,
                  total: total,
                  share: shares[index],
                  onTap: widget.range == null || slice.categoryId == null
                      ? null
                      : () => ReportLinks.category(
                          context,
                          ref,
                          categoryId: slice.categoryId!,
                          name: slice.label,
                          range: widget.range!,
                          type: showIncome
                              ? TransactionType.income
                              : TransactionType.expense,
                        ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.slice,
    required this.total,
    required this.share,
    this.onTap,
  });

  final PieSlice slice;
  final int total;

  /// Its percent; those of all the rows add up to 100.
  final String share;

  /// Lists the entries of the category.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      key: ValueKey('legend-${slice.categoryId ?? 'others'}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: _withBar(
          theme,
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Color(slice.color),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  slice.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 40,
                child: Text(
                  share,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodySmall?.tabular.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // A long amount in big letters shrinks, so the row still fits.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.36,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatPoisha(slice.amount),
                    style: theme.textTheme.bodyMedium?.tabular,
                  ),
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The row with the bar of its share under it.
  Widget _withBar(ThemeData theme, Widget row) => Column(
    children: [
      row,
      const SizedBox(height: 4),
      GrowingBar(
        radius: 3,
        value: total <= 0 ? 0 : slice.amount / total,
        minHeight: 6,
        color: Color(slice.color),
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
      ),
    ],
  );
}

/// Bars of income and expense for the last months.
class IncomeExpenseBarCard extends ConsumerWidget {
  const IncomeExpenseBarCard({required this.months, super.key});

  /// Oldest first.
  final List<MonthTotals> months;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomeHidden = ref.watch(incomeHiddenProvider);
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final hasData = months.any(
      (m) => (!incomeHidden && m.totals.income > 0) || m.totals.expense > 0,
    );

    // The chart axis uses plain numbers, in taka. Exact amounts are shown from
    // the integer poisha values when a bar is touched.
    BarChartRodData rod(int poisha, Color color) => BarChartRodData(
      toY: poisha / poishaPerTaka,
      color: color,
      width: 10,
      borderRadius: const BorderRadius.vertical(top: Corners.tinyRadius),
    );

    return Card(
      key: const ValueKey('income-expense-chart'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardTitle(
              incomeHidden ? tr('Spending by month') : tr('Income vs expense'),
            ),
            const SizedBox(height: 12),
            if (!hasData)
              Text(
                tr('No income or expense in these months.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else ...[
              SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      topTitles: const AxisTitles(),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) => SideTitleWidget(
                            meta: meta,
                            child: Text(
                              shortMonthLabel(months[value.toInt()].month),
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, groupIndex, rodData, rodIndex) {
                          final totals = months[groupIndex].totals;
                          final isIncome = !incomeHidden && rodIndex == 0;
                          return BarTooltipItem(
                            '${isIncome ? tr('Income') : tr('Expense')}\n'
                            '${formatPoisha(isIncome ? totals.income : totals.expense)}',
                            TextStyle(
                              color: isIncome ? colors.income : colors.expense,
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < months.length; i++)
                        BarChartGroupData(
                          x: i,
                          barsSpace: 4,
                          barRods: [
                            if (!incomeHidden)
                              rod(months[i].totals.income, colors.income),
                            rod(months[i].totals.expense, colors.expense),
                          ],
                        ),
                    ],
                  ),
                  // The bars ease to the new figures, unless the phone or Fun
                  // mode asks for no motion.
                  duration: motionOff(context) ? Duration.zero : Motion.normal,
                  curve: Curves.easeOutCubic,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!incomeHidden) ...[
                    _LegendDot(color: colors.income, label: tr('Income')),
                    const SizedBox(width: 16),
                  ],
                  _LegendDot(color: colors.expense, label: tr('Expense')),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// The biggest single expenses of the period.
class TopExpensesCard extends StatelessWidget {
  const TopExpensesCard({required this.items, super.key});

  /// Biggest first.
  final List<TransactionItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      key: const ValueKey('top-expenses'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: _CardTitle(tr('Top expenses')),
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Text(
                tr('No expenses in this period.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final item in items)
              TransactionTile(
                key: ValueKey('top-${item.id}'),
                item: item,
                showDate: true,
                onTap: () => context.push(AppRoutes.editTransaction(item.id)),
              ),
        ],
      ),
    );
  }
}

/// Income and expense of each account in the period.
class AccountBreakdownCard extends ConsumerWidget {
  const AccountBreakdownCard({required this.accounts, this.range, super.key});

  /// The period, so a tap on an account can list its entries.
  final DateRange? range;

  /// The busiest first.
  final List<AccountTotal> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomeHidden = ref.watch(incomeHiddenProvider);
    final theme = Theme.of(context);
    final colors = context.financeColors;

    return Card(
      key: const ValueKey('account-breakdown'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardTitle(tr('By account')),
            const SizedBox(height: 8),
            if (accounts.isEmpty)
              Text(
                tr('No income or expense in this period.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            for (final account in accounts)
              InkWell(
                key: ValueKey('account-total-${account.accountId}'),
                onTap: range == null
                    ? null
                    : () => ReportLinks.account(
                        context,
                        accountId: account.accountId,
                        name: account.name,
                        range: range!,
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          account.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (account.income > 0)
                              incomeHidden
                                  ? HiddenIncome(
                                      style: theme.textTheme.bodySmall?.tabular
                                          .copyWith(color: colors.income),
                                    )
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '+${formatPoisha(account.income)}',
                                        style: theme
                                            .textTheme
                                            .bodySmall
                                            ?.tabular
                                            .copyWith(color: colors.income),
                                      ),
                                    ),
                            if (account.expense > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  formatPoisha(-account.expense),
                                  style: theme.textTheme.bodySmall?.tabular
                                      .copyWith(color: colors.expense),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (range != null)
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
