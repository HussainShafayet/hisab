import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/core/widgets/growing_bar.dart';
import 'package:hishab/features/budget/domain/safe_to_spend.dart';
import 'package:hishab/features/dashboard/presentation/widgets/afford_sheet.dart';

/// "You can spend today": the daily share of what is left of the month's
/// budget, after the bills still to come. Without a budget it invites to set
/// one.
class SafeToSpendCard extends StatelessWidget {
  const SafeToSpendCard({
    required this.figures,
    this.totalBalance = 0,
    this.canAfford = true,
    super.key,
  });

  /// Whether "Can I afford it?" is offered (a Standard feature).
  final bool canAfford;

  /// Null when the month has no overall budget.
  final SafeToSpend? figures;

  /// The money in the accounts that count, for "Can I afford it?".
  final int totalBalance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final safe = figures;

    return ArtCard(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      icon: Icons.account_balance_wallet,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            safe == null
                ? Column(
                    key: const ValueKey('safe-no-budget'),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              tr(
                                'Set a monthly budget and Taka Gelo Koi tells you how '
                                'much you can spend each day.',
                              ),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                      // Under the text, so a long button label has room.
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => context.go(AppRoutes.budget),
                          child: Text(tr('Set budget')),
                        ),
                      ),
                    ],
                  )
                : _Figures(safe: safe, expense: colors.expense),
            if (canAfford)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: const ValueKey('afford-button'),
                  onPressed: () => showAffordSheet(
                    context,
                    safe: safe,
                    totalBalance: totalBalance,
                  ),
                  icon: const Icon(Icons.help_outline, size: 18),
                  label: Text(tr('Can I afford it?')),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Figures extends StatelessWidget {
  const _Figures({required this.safe, required this.expense});

  final SafeToSpend safe;
  final Color expense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final bad = safe.isUsedUp || safe.isOverToday;

    final String headline;
    final String label;
    if (safe.isUsedUp) {
      headline = formatPoisha(-safe.remaining);
      label = tr('Over the budget, counting the bills to come');
    } else if (safe.isOverToday) {
      headline = formatPoisha(-safe.leftToday);
      label = tr('Over today\'s share');
    } else {
      headline = formatPoisha(safe.leftToday);
      label = tr('You can spend today');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              bad ? Icons.warning_amber_rounded : Icons.payments_outlined,
              size: 20,
              color: bad ? expense : theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                key: const ValueKey('safe-label'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          headline,
          key: const ValueKey('safe-amount'),
          style: theme.textTheme.headlineSmall?.tabular.copyWith(
            fontWeight: FontWeight.w700,
            color: bad ? expense : null,
          ),
        ),
        if (!safe.isUsedUp) ...[
          const SizedBox(height: 8),
          GrowingBar(
            value: safe.usedToday,
            minHeight: 6,
            color: safe.isOverToday ? expense : null,
          ),
          const SizedBox(height: 8),
          Text(
            tr('{share} a day · {spent} spent today', {
              'share': formatPoisha(safe.perDay),
              'spent': formatPoisha(safe.spentToday),
            }),
            key: const ValueKey('safe-detail'),
            style: muted,
          ),
        ],
        const SizedBox(height: 2),
        Text(_note(safe), key: const ValueKey('safe-note'), style: muted),
      ],
    );
  }

  /// What was left at the start of today. When the month was already over
  /// budget it says so, instead of a minus sign inside a sentence.
  static String _note(SafeToSpend safe) {
    final left = safe.budget - safe.spentBeforeToday;
    final bills = safe.upcomingBills;
    if (left < 0) {
      final args = {
        'over': formatPoisha(-left),
        'days': safe.daysLeft,
        'bills': formatPoisha(bills),
      };
      return bills > 0
          ? tr(
              'At the start of today the budget was already {over} over, with '
              '{days} days to go and {bills} of bills still to come.',
              args,
            )
          : tr(
              'At the start of today the budget was already {over} over, with '
              '{days} days to go.',
              args,
            );
    }
    final args = {
      'left': formatPoisha(left),
      'days': safe.daysLeft,
      'bills': formatPoisha(bills),
    };
    return bills > 0
        ? tr(
            'At the start of today {left} of the budget was left for {days} days, after '
            '{bills} of bills still to come.',
            args,
          )
        : tr(
            'At the start of today {left} of the budget was left for {days} days.',
            args,
          );
  }
}
