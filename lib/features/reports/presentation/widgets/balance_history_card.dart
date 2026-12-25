import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/date_labels.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/features/reports/domain/balance_point.dart';
import 'package:hishab/features/reports/presentation/providers/reports_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// Whether the total balance grows or shrinks: a line through the end of each
/// of the last months, up to now. Left out until there are two months.
class BalanceHistoryCard extends ConsumerWidget {
  const BalanceHistoryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points =
        ref.watch(balanceHistoryProvider).value ?? const <BalancePoint>[];
    if (points.length < 2) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = context.financeColors;
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideBalances));
    final change = points.last.balance - points.first.balance;
    final color = change < 0 ? colors.expense : colors.income;
    final title = tr('Total balance over time');

    return Card(
      key: const ValueKey('balance-history'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(
                  change < 0 ? Icons.trending_down : Icons.trending_up,
                  color: color,
                  size: 20,
                ),
                Text(
                  hidden
                      ? hiddenAmountText
                      : '${change > 0 ? '+' : ''}${formatPoisha(change)}',
                  key: const ValueKey('balance-change'),
                  style: theme.textTheme.titleMedium?.tabular.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  tr('since the end of {month}', {
                    'month': monthLabel(points.first.month),
                  }),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Semantics(
              label: title,
              child: SizedBox(
                height: 160,
                child: _Line(points: points, color: color, hidden: hidden),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.points,
    required this.color,
    required this.hidden,
  });

  final List<BalancePoint> points;
  final Color color;

  /// Balances are hidden: the line stays, touching it tells no amount.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The axis uses plain numbers, in taka; the exact amounts are shown from
    // the integer poisha values when a point is touched.
    final values = [for (final p in points) p.balance / poishaPerTaka];
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    // A flat line runs through the middle.
    final room = high == low ? 1.0 : (high - low) * 0.15;
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: points.length - 1,
        minY: low - room,
        maxY: high + room,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            // Where money turns into debt, when the line crosses it.
            if (low < 0 && high > 0)
              HorizontalLine(
                y: 0,
                color: theme.colorScheme.outline,
                strokeWidth: 1,
                dashArray: const [4, 4],
              ),
          ],
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          topTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 28,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                child: Text(
                  value == points.length - 1
                      ? tr('Now')
                      : shortMonthLabel(points[value.toInt()].month),
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          enabled: !hidden,
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => theme.colorScheme.inverseSurface,
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  formatPoisha(points[spot.spotIndex].balance),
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
              getDotPainter: (_, _, _, index) => FlDotCirclePainter(
                radius: index == points.length - 1 ? 5 : 3,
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
    );
  }
}
