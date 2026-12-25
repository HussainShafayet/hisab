import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/amount_shift.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:intl/intl.dart';

/// The balance of one account through one month, as a line, with what it was
/// at the start and what it became.
class DayBalanceCard extends StatelessWidget {
  const DayBalanceCard({
    required this.month,
    required this.balances,
    required this.hidden,
    super.key,
  });

  final DateTime month;

  /// From `dayBalances`: the start of the month, then the end of each day.
  final List<int> balances;

  /// Balances are hidden: the line stays, without any amount.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // The line uses plain numbers, in taka; the amounts come from the poisha.
    final values = [for (final balance in balances) balance / poishaPerTaka];
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    // A flat line runs through the middle.
    final room = high == low ? 1.0 : (high - low) * 0.15;
    final last = balances.length - 1;
    final title = tr('Balance day by day');
    String dayName(int day) =>
        DateFormat('d MMM')
            .format(DateTime(month.year, month.month, day == 0 ? 1 : day));

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(title, style: theme.textTheme.titleSmall),
                ),
                if (!hidden) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: AmountShift(
                      before: balances.first,
                      after: balances.last,
                      beforeKey: const ValueKey('month-start-balance'),
                      afterKey: const ValueKey('month-end-balance'),
                      beforeStyle: muted?.tabular,
                      afterStyle: theme.textTheme.titleSmall?.tabular.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Semantics(
              label: title,
              child: SizedBox(
                height: 96,
                child: LineChart(
                  LineChartData(
                    minX: 0,
                    maxX: last.toDouble(),
                    minY: low - room,
                    maxY: high + room,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    extraLinesData: ExtraLinesData(
                      horizontalLines: [
                        // Below zero from here, when the line crosses it.
                        if (low < 0 && high > 0)
                          HorizontalLine(
                            y: 0,
                            color: theme.colorScheme.outline,
                            strokeWidth: 1,
                            dashArray: const [4, 4],
                          ),
                      ],
                    ),
                    lineTouchData: LineTouchData(
                      enabled: !hidden,
                      touchTooltipData: LineTouchTooltipData(
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipColor: (_) =>
                            theme.colorScheme.inverseSurface,
                        getTooltipItems: (spots) => [
                          for (final spot in spots)
                            LineTooltipItem(
                              '${spot.spotIndex == 0 ? tr('Start of the month') : dayName(spot.spotIndex)}\n'
                              '${formatPoisha(balances[spot.spotIndex])}',
                              TextStyle(
                                color: theme.colorScheme.onInverseSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [
                          for (final (i, value) in values.indexed)
                            FlSpot(i.toDouble(), value),
                        ],
                        color: color,
                        barWidth: 3,
                        isStrokeCapRound: true,
                        isStrokeJoinRound: true,
                        dotData: FlDotData(
                          checkToShowDot: (spot, _) => spot.x == last,
                          getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                            radius: 5,
                            color: color,
                            strokeWidth: 2,
                            strokeColor: theme.colorScheme.surface,
                          ),
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              color.withValues(alpha: 0.28),
                              color.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  duration: motionOff(context) ? Duration.zero : Motion.normal,
                  curve: Curves.easeOutCubic,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(dayName(0), style: muted),
                Text(dayName(last), style: muted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
