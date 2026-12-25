import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/card_art.dart';
import 'package:hishab/core/widgets/growing_bar.dart';
import 'package:hishab/core/widgets/hero_panel.dart';
import 'package:hishab/core/widgets/time_picking.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';
import 'package:hishab/features/categories/presentation/widgets/category_avatar.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/hidden_income.dart';
import 'package:hishab/features/transactions/domain/day_groups.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:intl/intl.dart';

/// One row of the transaction list. Income is green with a plus, expense is
/// red with a minus and a transfer is neutral.
class TransactionTile extends ConsumerWidget {
  const TransactionTile({
    required this.item,
    this.onTap,
    this.onLongPress,
    this.showDate = false,
    this.selected = false,
    this.categoryPath,
    super.key,
  });

  /// Where the category sits, like `Food › Kacha bazar`, for a category inside
  /// another. Shown first under the title.
  final String? categoryPath;

  /// Put the date before the account, for lists that are not grouped by day.
  final bool showDate;

  final TransactionItem item;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// The row is picked, while several are being chosen: a tick takes the
  /// place of the category's picture and the row is tinted.
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomeHidden = ref.watch(incomeHiddenProvider);
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final isTransfer = item.type == TransactionType.transfer;

    final (amountText, amountColor) = switch (item.type) {
      TransactionType.income => (
        '+${formatPoisha(item.amount)}',
        colors.income,
      ),
      TransactionType.expense => (formatPoisha(-item.amount), colors.expense),
      TransactionType.transfer => (
        formatPoisha(item.amount),
        theme.colorScheme.onSurface,
      ),
    };

    final details = [
      ?categoryPath,
      if (showDate) DateFormat('d MMM').format(item.date),
      isTransfer
          ? '${item.accountName} → ${item.toAccountName ?? '?'}'
          : item.accountName,
      if (item.usdAmount != null) formatUsd(item.usdAmount!),
      if (item.tagName != null) '#${item.tagName}',
      if (item.feeling == Feeling.regret) tr('Regret'),
      if (item.hasReceipt) tr('Receipt'),
      // A correction is not real income or spending, so it is drawn in the
      // neutral color and says why the day and month totals skip it.
      if (item.isAdjustment)
        (item.note.isEmpty || item.note == balanceAdjustmentNote)
            ? tr('Balance fix, not in your totals')
            : tr('{note} · not in your totals', {'note': item.noteLabel})
      else if (item.note.isNotEmpty)
        item.noteLabel,
    ];

    return ListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      selected: selected,
      selectedTileColor: theme.colorScheme.primaryContainer.withValues(
        alpha: 0.5,
      ),
      leading: selected
          ? _Mark(
              Icons.check,
              ground: theme.colorScheme.primary,
              ink: theme.colorScheme.onPrimary,
            )
          : isTransfer
          ? _Mark(
              Icons.swap_horiz,
              ground: theme.colorScheme.secondaryContainer,
              ink: theme.colorScheme.onSecondaryContainer,
            )
          : CategoryAvatar(
              icon: item.categoryIcon ?? 'category',
              color: item.categoryColor ?? 0xFF9E9E9E,
              square: true,
            ),
      title: Text(
        isTransfer ? tr('Transfer') : item.categoryLabel ?? tr('No category'),
      ),
      subtitle: Text(
        details.join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      // A ListTile fails to lay out when the trailing widget takes the whole
      // row, which a big amount in large text can do. So the amount gets at
      // most 40% of the width and shrinks to fit.
      trailing: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.4,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: () {
            final style = theme.textTheme.titleMedium?.tabular.copyWith(
              color: item.isAdjustment
                  ? theme.colorScheme.onSurface
                  : amountColor,
              fontWeight: FontWeight.w600,
            );
            // Income is a secret while it is hidden; a balance fix is not.
            final amount =
                incomeHidden &&
                    item.type == TransactionType.income &&
                    !item.isAdjustment
                ? HiddenIncome(style: style)
                : Text(amountText, style: style);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                amount,
                Text(
                  formatClockTime(item.date),
                  key: ValueKey('tile-time-${item.id}'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            );
          }(),
        ),
      ),
    );
  }
}

/// The icon of a row that has no category, on a rounded square like theirs.
class _Mark extends StatelessWidget {
  const _Mark(this.icon, {required this.ground, required this.ink});

  final IconData icon;
  final Color ground;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: ground, borderRadius: Corners.small),
      child: Icon(icon, color: ink),
    );
  }
}

/// The header above the transactions of one day: the date on the left and
/// the day's income and expense on the right.
class DayHeader extends ConsumerWidget {
  const DayHeader({
    required this.group,
    required this.label,
    this.busiest,
    super.key,
  });

  final DayGroup group;
  final String label;

  /// What the day with the most spending spent (`busiestDay`): this day's bar is
  /// its part of that. Null for no bar.
  final int? busiest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomeHidden = ref.watch(incomeHiddenProvider);
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final style = theme.textTheme.labelLarge?.tabular;

    final busiest = this.busiest;
    final row = Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        // The amounts sit on the right and shrink instead of overflowing
        // when they are big.
        Expanded(
          flex: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (group.income > 0)
                  incomeHidden
                      ? HiddenIncome(
                          style: style?.copyWith(color: colors.income),
                        )
                      : Text(
                          '+${formatPoisha(group.income)}',
                          style: style?.copyWith(color: colors.income),
                        ),
                if (group.income > 0 && group.expense > 0)
                  const SizedBox(width: 12),
                if (group.expense > 0)
                  Text(
                    formatPoisha(-group.expense),
                    style: style?.copyWith(color: colors.expense),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: busiest == null || group.expense <= 0
          ? row
          : Column(
              children: [
                row,
                const SizedBox(height: 4),
                // Only a picture of the figure above it.
                ExcludeSemantics(
                  child: GrowingBar(
                    key: const ValueKey('day-bar'),
                    value: group.expense / busiest,
                    minHeight: 4,
                    color: colors.expense.withValues(alpha: 0.6),
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
    );
  }
}

/// A row of a day's list, drawn as one piece of the day's card.
class GroupedRow extends StatelessWidget {
  const GroupedRow({
    required this.first,
    required this.last,
    required this.child,
    super.key,
  });

  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const corner = Corners.cardRadius;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.vertical(
          top: first ? corner : Radius.zero,
          bottom: last ? corner : Radius.zero,
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

/// What came in, what went out and what was kept of the transactions being
/// listed.
class TransactionSummary extends ConsumerWidget {
  const TransactionSummary({
    required this.income,
    required this.expense,
    this.hideAmounts = false,
    this.footer,
    super.key,
  });

  final int income;
  final int expense;

  /// Shows dots instead of all three, for Home while balances are hidden.
  final bool hideAmounts;

  /// More about the same entries, inside the card under the figures.
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final masked = hideAmounts
        ? const Text(hiddenAmountText, style: TextStyle(color: Colors.white))
        : null;
    final incomeHidden = ref.watch(incomeHiddenProvider);
    final balance = income - expense;
    const white = TextStyle(color: Colors.white);

    return HeroPanel(
      art: CardArt.coin,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        children: [
          Row(
            children: [
              _SummaryCell(
                label: tr('In'),
                amount: income,
                color: heroIncome,
                hidden:
                    masked ??
                    (incomeHidden
                        ? HiddenIncome(
                            spent: spentShare(income: income, expense: expense),
                            style: white,
                          )
                        : null),
              ),
              _SummaryCell(
                label: tr('Out'),
                amount: expense,
                color: heroExpense,
                hidden: masked,
              ),
              // What was kept would give the income away.
              _SummaryCell(
                label: balance < 0 && masked == null && !incomeHidden
                    ? tr('Overspent')
                    : tr('Kept'),
                amount: balance,
                color: balance < 0 ? heroLow : Colors.white,
                hidden:
                    masked ??
                    (incomeHidden ? const HiddenIncome(style: white) : null),
              ),
            ],
          ),
          if (footer != null) ...[const SizedBox(height: 12), footer!],
        ],
      ),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.label,
    required this.amount,
    required this.color,
    this.hidden,
  });

  final String label;
  final int amount;
  final Color? color;

  /// Shown instead of the amount while income is hidden.
  final Widget? hidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: heroSoft),
          ),
          const SizedBox(height: 2),
          hidden ??
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatPoisha(amount),
                  style: theme.textTheme.titleSmall?.tabular.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
