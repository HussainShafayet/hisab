import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/core/widgets/card_art.dart';
import 'package:hishab/core/widgets/growing_bar.dart';
import 'package:hishab/core/widgets/hero_panel.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/features/budget/domain/budget_insights.dart';
import 'package:hishab/features/budget/domain/budget_item.dart';
import 'package:hishab/features/budget/domain/budget_placement.dart';
import 'package:hishab/features/budget/domain/budget_progress.dart';
import 'package:hishab/features/budget/presentation/widgets/budget_progress_bar.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/categories/presentation/widgets/category_avatar.dart';
import 'package:hishab/features/dashboard/presentation/widgets/home_hero.dart';

/// "৳2,500.00 left", "Nothing left" or "Over by ৳500.00".
String budgetRemainingText(BudgetProgress progress) {
  final remaining = progress.remaining;
  if (remaining > 0) {
    return tr('{amount} left', {'amount': formatPoisha(remaining)});
  }
  if (remaining == 0) return tr('Nothing left');
  return tr('Over by {amount}', {'amount': formatPoisha(-remaining)});
}

/// "৳120.00 per day · 21 days left", or null when it does not apply (the
/// month is over, or nothing is left).
String? budgetPerDayText(
  BudgetProgress progress, {
  required DateTime month,
  required DateTime today,
}) {
  final days = daysLeftInMonth(month, today);
  final perDay = remainingPerDay(
    remaining: progress.remaining,
    month: month,
    today: today,
  );
  if (days == null || perDay == null || perDay == 0) return null;
  final args = {'amount': formatPoisha(perDay), 'days': days};
  return days == 1
      ? tr('{amount} per day · 1 day left', args)
      : tr('{amount} per day · {days} days left', args);
}

/// The overall budget of the month, big, at the top of the screen.
class OverallBudgetCard extends StatelessWidget {
  const OverallBudgetCard({
    required this.item,
    required this.month,
    required this.today,
    required this.onTap,
    this.spentOnce = 0,
    this.billsToCome = 0,
    this.showPace = true,
    super.key,
  });

  final BudgetItem item;
  final DateTime month;
  final DateTime today;
  final VoidCallback onTap;

  /// Whether the pace chip and where the month may end are shown. They belong
  /// to Standard; Light keeps the bar and the figures.
  final bool showPace;

  /// Spent on bills and big things, which the pace does not repeat.
  final int spentOnce;

  /// Recurring expenses still to come this month.
  final int billsToCome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = item.progress;
    final days = daysLeftInMonth(month, today);
    final daily = remainingPerDay(
      remaining: progress.remaining,
      month: month,
      today: today,
    );
    final pace = !showPace
        ? null
        : budgetPace(
            limit: progress.limit,
            spent: progress.spent,
            month: month,
            today: today,
            spentOnce: spentOnce,
            billsToCome: billsToCome,
          );
    // Only while the month is going: after it, the total is already known.
    final projected =
        showPace && today.isBefore(addMonths(monthStart(month), 1))
        ? projectedSpend(
            spent: progress.spent,
            month: month,
            today: today,
            spentOnce: spentOnce,
            billsToCome: billsToCome,
          )
        : null;

    final ring = heroRingColor(progress.level);
    final gone = showPace ? monthGone(month, today) : null;
    final small = theme.textTheme.bodySmall?.copyWith(color: heroSoft);

    return HeroPanel(
      art: CardArt.target,
      key: const ValueKey('overall-budget'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 104,
                height: 104,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: AnimatedFraction(
                        value: progress.fraction,
                        builder: (context, value) => CircularProgressIndicator(
                          value: value,
                          strokeWidth: 12,
                          color: ring,
                          backgroundColor: Palette.heroTrack,
                        ),
                      ),
                    ),
                    if (gone != null)
                      Transform.rotate(
                        key: const ValueKey('overall-today-mark'),
                        angle: gone * 2 * math.pi,
                        child: const _RingMark(),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          localizeDigits('${progress.percent}%'),
                          style: theme.textTheme.headlineSmall?.tabular
                              .copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            progress.remaining < 0
                                ? tr('Over the budget by')
                                : tr('Left to spend'),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: heroSoft,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: heroSoft,
                        ),
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatPoisha(progress.remaining.abs()),
                        key: const ValueKey('overall-remaining'),
                        style: theme.textTheme.headlineMedium?.tabular.copyWith(
                          color: progress.level == BudgetLevel.ok
                              ? Colors.white
                              : ring,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      tr('Spent {spent} of {limit}', {
                        'spent': formatPoisha(progress.spent),
                        'limit': formatPoisha(progress.limit),
                      }),
                      style: small,
                    ),
                    if (pace != null) ...[
                      const SizedBox(height: 8),
                      HeroChip(
                        Text(
                          switch (pace) {
                            BudgetPace.onTrack => tr('On track'),
                            BudgetPace.fast => tr('A bit fast'),
                            BudgetPace.slow => tr('Going easy'),
                          },
                          key: const ValueKey('overall-pace'),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Palette.onPill,
                          ),
                        ),
                        background: pace == BudgetPace.fast
                            ? heroAmber
                            : heroIncome,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (item.carriedOver > 0) ...[
            const SizedBox(height: 8),
            Text(
              tr('Includes {amount} left over from last month', {
                'amount': formatPoisha(item.carriedOver),
              }),
              key: const ValueKey('overall-carried'),
              style: small,
            ),
          ],
          if (projected != null || (daily != null && daily != 0)) ...[
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (days != null && daily != null && daily != 0)
                    Expanded(
                      child: HeroTile(
                        key: const ValueKey('overall-per-day'),
                        label: days == 1
                            ? tr('A day, 1 day left')
                            : tr('A day, {days} days left', {'days': days}),
                        value: HeroFigure(formatPoisha(daily)),
                      ),
                    ),
                  if (projected != null && daily != null && daily != 0)
                    const SizedBox(width: 8),
                  if (projected != null)
                    Expanded(
                      child: HeroTile(
                        key: const ValueKey('overall-projection'),
                        label: tr('Month may end at'),
                        value: HeroFigure(
                          formatPoisha(projected),
                          color: projected > progress.limit
                              ? heroExpense
                              : Colors.white,
                        ),
                        note: projected > progress.limit
                            ? tr('{over} over the budget', {
                                'over': formatPoisha(
                                  projected - progress.limit,
                                ),
                              })
                            : tr('Within the budget'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Today on the ring of the month: a short line across it, at the top until it
/// is turned.
class _RingMark extends StatelessWidget {
  const _RingMark();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -10,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 4,
              height: 20,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: Corners.tiny,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A category's budget: name, how much is used, a bar and what is left.
class CategoryBudgetTile extends StatelessWidget {
  const CategoryBudgetTile({
    required this.item,
    required this.month,
    required this.today,
    required this.onTap,
    this.placement = const BudgetPlacement(),
    this.onShowEntries,
    this.showPace = true,
    super.key,
  });

  /// Opens the list of what was spent against this budget.
  final VoidCallback? onShowEntries;

  final BudgetItem item;
  final DateTime month;
  final DateTime today;
  final VoidCallback onTap;

  /// Whether today is marked on the bar.
  final bool showPace;

  /// Where the category sits, shown so same-named budgets can be told apart.
  final BudgetPlacement placement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = item.progress;
    final color = budgetLevelColor(context, progress.level);
    final perDay = budgetPerDayText(progress, month: month, today: today);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CategoryAvatar(
              icon: item.categoryIcon ?? 'category',
              color: item.categoryColor ?? 0xFF9E9E9E,
              radius: 22,
              square: true,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.categoryLabel ?? tr('Category'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            budgetRemainingText(progress),
                            key: ValueKey('budget-left-${item.categoryId}'),
                            style: theme.textTheme.titleSmall?.tabular.copyWith(
                              color: progress.level == BudgetLevel.ok
                                  ? theme.colorScheme.onSurface
                                  : color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (placement.parentPath != null)
                    Text(
                      placement.parentPath!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  if (placement.insideOver(progress.limit))
                    Text(
                      tr(
                        'The budgets inside add up to {amount}, more than this one',
                        {'amount': formatPoisha(placement.insideLimits)},
                      ),
                      key: ValueKey('budget-inside-over-${item.categoryId}'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  if (placement.countedIn != null)
                    Text(
                      tr('Also counted in the {name} budget', {
                        'name': placement.countedIn,
                      }),
                      style: muted?.copyWith(fontStyle: FontStyle.italic),
                    ),
                  if (item.carriedOver > 0)
                    Text(
                      tr('Includes {amount} left over from last month', {
                        'amount': formatPoisha(item.carriedOver),
                      }),
                      key: ValueKey('carried-${item.categoryId}'),
                      style: muted,
                    ),
                  const SizedBox(height: 8),
                  BudgetProgressBar(
                    progress: progress,
                    today: showPace ? monthGone(month, today) : null,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            tr('Spent {spent} of {limit}', {
                              'spent': formatPoisha(progress.spent),
                              'limit': formatPoisha(progress.limit),
                            }),
                            style: muted,
                          ),
                        ),
                      ),
                      if (onShowEntries != null)
                        IconButton(
                          key: ValueKey('budget-entries-${item.categoryId}'),
                          tooltip: tr('See what was spent'),
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.receipt_long, size: 20),
                          onPressed: onShowEntries,
                        ),
                      Text(
                        localizeDigits('${progress.percent}%'),
                        style: theme.textTheme.labelLarge?.tabular.copyWith(
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  if (perDay != null) Text(perDay, style: muted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How much of the monthly budget the category budgets plan for, and a warning
/// when they ask for more than there is.
class BudgetPlanCard extends StatelessWidget {
  const BudgetPlanCard({required this.allocation, super.key});

  final BudgetAllocation allocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final share = allocation.limit <= 0
        ? 0.0
        : (allocation.planned / allocation.limit).clamp(0.0, 1.0);
    final over = allocation.over;
    return ArtCard(
      icon: Icons.map,
      tone: BadgeTone.teal,
      key: const ValueKey('budget-plan'),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Planned in categories'),
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            GrowingBar(
              barKey: const ValueKey('plan-bar'),
              value: share,
              minHeight: 8,
              color: over ? colors.expense : theme.colorScheme.primary,
            ),
            const SizedBox(height: 8),
            Text(
              tr('{planned} of {limit} is planned', {
                'planned': formatPoisha(allocation.planned),
                'limit': formatPoisha(allocation.limit),
              }),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 2),
            Text(
              over
                  ? tr('The categories ask for {amount} more than the month.', {
                      'amount': formatPoisha(-allocation.unplanned),
                    })
                  : tr('{amount} is not planned yet.', {
                      'amount': formatPoisha(allocation.unplanned),
                    }),
              key: const ValueKey('plan-note'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: over
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Spending that no category budget covers, with a button to give the biggest
/// groups a budget.
class UnbudgetedCard extends StatelessWidget {
  const UnbudgetedCard({
    required this.spending,
    required this.onSetBudget,
    super.key,
  });

  final UnbudgetedSpending spending;

  /// Asked to give a top-level category a budget.
  final ValueChanged<int> onSetBudget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return ArtCard(
      icon: Icons.search,
      tone: BadgeTone.orange,
      key: const ValueKey('budget-unbudgeted'),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      // Amber, so it reads as something still to do.
      color: dark ? Palette.noteDark : Palette.noteLight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Spent with no budget'), style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(
              formatPoisha(spending.total),
              key: const ValueKey('unbudgeted-total'),
              style: theme.textTheme.titleLarge?.tabular,
            ),
            const SizedBox(height: 4),
            for (final group in spending.top)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${categoryLabel(group.name)} · '
                        '${formatPoisha(group.total)}',
                        key: ValueKey('unbudgeted-${group.categoryId}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (group.categoryId != null)
                      TextButton(
                        key: ValueKey('set-budget-${group.categoryId}'),
                        onPressed: () => onSetBudget(group.categoryId!),
                        child: Text(tr('Set budget')),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
