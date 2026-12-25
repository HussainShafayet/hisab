import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/date_labels.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/features/reports/domain/period_totals.dart';
import 'package:hishab/features/reports/presentation/widgets/report_card_title.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';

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
            ReportCardTitle(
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
