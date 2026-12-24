import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/features/dashboard/domain/money_lasts.dart';
import 'package:hishab/features/recurring/presentation/widgets/due_recurring_card.dart';

/// "How long your money lasts": the money in the accounts over what was spent
/// a day lately, as days and the day it runs out, and whether it reaches the
/// next income. Nothing is shown before any spending was written down.
class MoneyLastsCard extends StatelessWidget {
  const MoneyLastsCard({required this.figures, required this.today, super.key});

  final MoneyLasts figures;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    if (figures.state == MoneyLastsState.tooEarly && figures.countedDays == 0) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final tight = figures.isTight;

    return ArtCard(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      icon: Icons.hourglass_bottom,
      key: const ValueKey('money-lasts'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  tight ? Icons.hourglass_bottom : Icons.hourglass_top,
                  size: 20,
                  color: tight ? colors.expense : theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr('How long your money lasts'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ..._body(context, theme, colors, muted, tight),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    ThemeData theme,
    FinanceColors colors,
    TextStyle? muted,
    bool tight,
  ) {
    switch (figures.state) {
      case MoneyLastsState.tooEarly:
        return [
          Text(
            tr(
              'Write down your spending for about a week, and Taka Gelo Koi tells '
              'you how long your money lasts.',
            ),
            key: const ValueKey('lasts-note'),
            style: theme.textTheme.bodyMedium,
          ),
        ];
      case MoneyLastsState.noMoney:
        return [
          Text(
            tr('There is no money left in your accounts to count.'),
            key: const ValueKey('lasts-note'),
            style: theme.textTheme.bodyMedium?.copyWith(color: colors.expense),
          ),
        ];
      case MoneyLastsState.noSpending:
        return [
          Text(
            tr(
              'You did not spend anything in the last {days} days, so there '
              'is nothing to count from.',
              {'days': figures.countedDays},
            ),
            key: const ValueKey('lasts-note'),
            style: theme.textTheme.bodyMedium,
          ),
        ];
      case MoneyLastsState.estimate:
        final runsOut = figures.runsOutOn;
        final income = figures.nextIncome;
        return [
          Text(
            figures.overAYear
                ? tr('More than a year')
                : tr('About {days}', {
                    'days': plural(figures.days, '1 day', '{n} days'),
                  }),
            key: const ValueKey('lasts-days'),
            style: theme.textTheme.headlineSmall?.tabular.copyWith(
              fontWeight: FontWeight.w700,
              color: tight ? colors.expense : null,
            ),
          ),
          if (runsOut != null) ...[
            const SizedBox(height: 2),
            Text(
              tr('Runs out around {date}', {
                'date': dueDayText(runsOut, today),
              }),
              key: const ValueKey('lasts-until'),
              style: theme.textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 4),
          Text(
            tr(
              'Counted from {rate} a day, your average of the last {days} '
              'days.',
              {
                'rate': formatPoisha(figures.perDay),
                'days': figures.countedDays,
              },
            ),
            key: const ValueKey('lasts-rate'),
            style: muted,
          ),
          if (income != null) ...[
            const SizedBox(height: 8),
            Text(
              tr('Next income: {title} on {date} (in {days}).', {
                'title': income.title,
                'date': dueDayText(income.day, today),
                'days': plural(income.daysAway, '1 day', '{n} days'),
              }),
              key: const ValueKey('lasts-income'),
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              figures.shortBy > 0
                  ? tr('The money runs out {days} before it.', {
                      'days': plural(figures.shortBy, '1 day', '{n} days'),
                    })
                  : tr('The money lasts until then.'),
              key: const ValueKey('lasts-verdict'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: figures.shortBy > 0 ? colors.expense : colors.income,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ];
    }
  }
}
