import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/hero_gradient.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/card_art.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/features/budget/domain/budget_item.dart';
import 'package:hishab/features/budget/domain/budget_progress.dart';
import 'package:hishab/features/budget/presentation/widgets/budget_cards.dart';
import 'package:hishab/features/reports/domain/period_totals.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/hidden_income.dart';
import 'package:intl/intl.dart';

const _soft = Palette.heroSoft;

/// The ring's color on the card's dark teal, which is the same in both themes.
Color heroRingColor(BudgetLevel level) => switch (level) {
  BudgetLevel.ok => Palette.gold,
  BudgetLevel.warning => Palette.heroWarning,
  BudgetLevel.over => Palette.heroOver,
};

/// The top of Home: what all accounts hold, what came and went this month, the
/// budget as a ring, and the spending of each day as a line.
class HomeHeroCard extends ConsumerWidget {
  const HomeHeroCard({
    required this.balance,
    required this.totals,
    required this.budget,
    required this.dailyExpense,
    required this.month,
    super.key,
  });

  final int balance;
  final PeriodTotals totals;
  final BudgetItem? budget;

  /// Spent on each day of the month up to today, in poisha.
  final List<int> dailyExpense;

  /// The first day of the month.
  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideBalances));
    final incomeHidden = ref.watch(incomeHiddenProvider);
    final big = theme.textTheme.displaySmall?.tabular.copyWith(
      fontWeight: FontWeight.w700,
      color: balance < 0 && !hidden ? Palette.heroLow : Colors.white,
    );
    final flowStyle = theme.textTheme.titleSmall?.tabular.copyWith(
      fontWeight: FontWeight.w600,
    );

    // A long amount, or big letters, shrinks to fit a small phone.
    Widget fit(Widget child) => Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: child,
      ),
    );

    Widget flow(String label, int amount, Color color, {Widget? covered}) =>
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            fit(
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(color: _soft),
              ),
            ),
            const SizedBox(width: 8),
            fit(
              hidden
                  ? Text(
                      hiddenAmountText,
                      style: flowStyle?.copyWith(color: color),
                    )
                  : covered ??
                        Text(
                          formatPoisha(amount),
                          style: flowStyle?.copyWith(color: color),
                        ),
            ),
          ],
        );

    return Container(
      key: const ValueKey('total-balance'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: heroDecoration(theme),
      clipBehavior: Clip.antiAlias,
      child: ArtBackdrop(
        art: CardArt.coin,
        atTop: true,
        sheen: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: Corners.hero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push(AppRoutes.accounts),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('Total balance'),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: _soft,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('toggle-balances'),
                        tooltip: hidden
                            ? tr('Show balances')
                            : tr('Hide balances'),
                        icon: Icon(
                          hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: _soft,
                        ),
                        onPressed: () => ref
                            .read(settingsRepositoryProvider)
                            .update((p) => p.copyWith(hideBalances: !hidden)),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: hidden
                                  ? Text(
                                      hiddenAmountText,
                                      key: const ValueKey('balance-hidden'),
                                      style: big,
                                    )
                                  : AnimatedAmount(poisha: balance, style: big),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 16,
                              runSpacing: 4,
                              children: [
                                flow(
                                  tr('In'),
                                  totals.income,
                                  Palette.heroIncome,
                                  covered: incomeHidden
                                      ? HiddenIncome(
                                          spent: spentShare(
                                            income: totals.income,
                                            expense: totals.expense,
                                          ),
                                          style: flowStyle?.copyWith(
                                            color: Colors.white,
                                          ),
                                        )
                                      : null,
                                ),
                                flow(
                                  tr('Out'),
                                  totals.expense,
                                  Palette.heroExpense,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      _BudgetRing(budget: budget),
                    ],
                  ),
                  if (dailyExpense.length > 1 &&
                      dailyExpense.any((amount) => amount > 0))
                    Padding(
                      padding: const EdgeInsets.only(top: 12, right: 12),
                      child: _SpendingLine(days: dailyExpense, month: month),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How much of the month's budget is used. A tap opens the Budget tab.
class _BudgetRing extends StatelessWidget {
  const _BudgetRing({required this.budget});

  /// Null when no overall budget is set for the month.
  final BudgetItem? budget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = budget;
    final small = theme.textTheme.labelSmall?.copyWith(color: _soft);

    return SizedBox(
      width: 112,
      // One thing to a screen reader: the ring and what is under it.
      child: MergeSemantics(
        child: InkWell(
          key: const ValueKey('budget-ring'),
          borderRadius: Corners.card,
          onTap: () => context.go(AppRoutes.budget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: item == null
                  ? [
                      const Icon(Icons.add_chart, size: 36, color: _soft),
                      const SizedBox(height: 4),
                      Text(
                        tr('No monthly budget'),
                        textAlign: TextAlign.center,
                        style: small,
                      ),
                    ]
                  : [
                      SizedBox(
                        width: 68,
                        height: 68,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: AnimatedFraction(
                                value: item.progress.fraction,
                                builder: (context, value) =>
                                    CircularProgressIndicator(
                                      value: value,
                                      strokeWidth: 8,
                                      color: heroRingColor(item.progress.level),
                                      backgroundColor: Palette.heroTrack,
                                    ),
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Text(
                                  localizeDigits('${item.progress.percent}%'),
                                  key: const ValueKey('ring-percent'),
                                  style: theme.textTheme.titleMedium?.tabular
                                      .copyWith(
                                        color: heroRingColor(
                                          item.progress.level,
                                        ),
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          budgetRemainingText(item.progress),
                          key: const ValueKey('ring-remaining'),
                          style: small,
                        ),
                      ),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The spending of each day of the month as a line.
class _SpendingLine extends StatelessWidget {
  const _SpendingLine({required this.days, required this.month});

  final List<int> days;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.labelSmall?.copyWith(color: _soft);
    return Semantics(
      label: tr('Spending of each day this month'),
      child: Column(
        children: [
          SizedBox(
            key: const ValueKey('hero-line'),
            height: 44,
            width: double.infinity,
            child: AnimatedFraction(
              value: 1,
              builder: (context, drawn) =>
                  CustomPaint(painter: _LinePainter(days, drawn)),
            ),
          ),
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              // The middle one is the long one. Each may shorten, so the three
              // fit with big letters.
              children: [
                for (final (flex, align, text) in [
                  (1, TextAlign.start, DateFormat('d MMM').format(month)),
                  (2, TextAlign.center, tr('Spending each day')),
                  (1, TextAlign.end, tr('Today')),
                ])
                  Expanded(
                    flex: flex,
                    child: Text(
                      localizeDigits(text),
                      textAlign: align,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: small,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.days, this.drawn);

  final List<int> days;

  /// How much of the line is there, from the left: 0 (none) to 1 (all).
  final double drawn;

  @override
  void paint(Canvas canvas, Size size) {
    final top = days.reduce((a, b) => a > b ? a : b);
    if (drawn <= 0 || top <= 0 || days.length < 2) return;
    // Room for the dot of today at the edge.
    const edge = 4.0;
    Offset point(int i) => Offset(
      edge + (size.width - 2 * edge) * i / (days.length - 1),
      size.height - edge - (size.height - 2 * edge) * days[i] / top,
    );
    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < days.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }
    final metric = path.computeMetrics().first;
    final length = metric.length * drawn;
    // The dot runs ahead of the line and stops at today.
    final tip = metric.getTangentForOffset(length)?.position ?? point(0);
    final line = metric.extractPath(0, length);
    final ground = Path.from(line)
      ..lineTo(tip.dx, size.height)
      ..lineTo(point(0).dx, size.height)
      ..close();
    canvas
      ..drawPath(
        ground,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.heroMintGlow, Palette.heroMintClear],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        line,
        Paint()
          ..color = Palette.heroMint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(tip, edge, Paint()..color = Palette.gold);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.days != days || old.drawn != drawn;
}
