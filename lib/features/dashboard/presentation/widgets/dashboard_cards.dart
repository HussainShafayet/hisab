import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/percent.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/core/widgets/card_flight.dart';
import 'package:hishab/core/widgets/growing_bar.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_card.dart';
import 'package:hishab/features/categories/presentation/widgets/category_avatar.dart';
import 'package:hishab/features/reports/domain/category_total.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/presentation/widgets/transaction_tile.dart';

/// A heading above a card, like "This month".
class DashboardHeading extends StatelessWidget {
  const DashboardHeading(this.text, {this.trailing, super.key});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.titleSmall),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// What was spent today and this week, side by side.
class SpendingTiles extends StatelessWidget {
  const SpendingTiles({required this.today, required this.week, super.key});

  final int today;
  final int week;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _SpendTile(
              key: const ValueKey('spent-today'),
              icon: Icons.today,
              label: tr('Spent today'),
              amount: today,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SpendTile(
              key: const ValueKey('spent-week'),
              icon: Icons.date_range,
              label: tr('Spent this week'),
              amount: week,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendTile extends StatelessWidget {
  const _SpendTile({
    required this.icon,
    required this.label,
    required this.amount,
    super.key,
  });

  final IconData icon;
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ArtCard(
      icon: icon,
      tone: BadgeTone.red,
      iconSize: 58,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatPoisha(amount),
                style: theme.textTheme.titleMedium?.tabular.copyWith(
                  color: context.financeColors.expense,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The categories with the most spending this month.
class TopCategoriesCard extends StatelessWidget {
  const TopCategoriesCard({
    required this.categories,
    required this.monthExpense,
    super.key,
  });

  final List<CategoryTotal> categories;

  /// All spending of the month, to show each category's share.
  final int monthExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rest =
        monthExpense - categories.fold<int>(0, (sum, c) => sum + c.total);
    // As on the river at the top: with the rest they add up to 100.
    final shares = percentShares([
      for (final category in categories) category.total,
      if (rest > 0) rest,
    ]);

    return Card(
      key: const ValueKey('top-categories'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: categories.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  tr('No spending this month yet.'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            : Column(
                children: [
                  for (final (index, category) in categories.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          CategoryAvatar(
                            icon: category.icon,
                            color: category.color,
                            radius: 16,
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
                                        category.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      formatPoisha(category.total),
                                      style:
                                          theme.textTheme.titleSmall?.tabular,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: GrowingBar(
                                        radius: 3,
                                        value: monthExpense <= 0
                                            ? 0
                                            : (category.total / monthExpense)
                                                  .clamp(0, 1),
                                        minHeight: 6,
                                        color: Color(category.color),
                                        backgroundColor: theme
                                            .colorScheme
                                            .surfaceContainerHighest,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 40,
                                      child: Text(
                                        shares[index],
                                        textAlign: TextAlign.end,
                                        style:
                                            theme.textTheme.bodySmall?.tabular,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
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

/// The latest transactions, with a way to see them all.
class RecentTransactionsCard extends StatelessWidget {
  const RecentTransactionsCard({required this.items, super.key});

  final List<TransactionItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      key: const ValueKey('recent-transactions'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      clipBehavior: Clip.antiAlias,
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('No transactions yet.'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    onPressed: () => context.push(AppRoutes.addTransaction),
                    child: Text(tr('Add transaction')),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                for (final item in items)
                  TransactionTile(
                    key: ValueKey('recent-${item.id}'),
                    item: item,
                    onTap: () =>
                        context.push(AppRoutes.editTransaction(item.id)),
                  ),
              ],
            ),
    );
  }
}

/// How wide a wallet card in the strip is. Wide enough for a name like "Money
/// Bag" and its kind ("Mobile banking") beside the balance (at 250 the name was
/// cut to "Money ..."), but never wider than the screen less its margins, so
/// the card fits a small phone.
double walletCardWidth(double screenWidth) =>
    math.min(280, math.max(screenWidth - 32, 200));

/// The accounts as a row of wallet cards that scrolls sideways, under the
/// total. Nothing when there are no accounts.
class WalletStrip extends ConsumerWidget {
  const WalletStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts =
        ref.watch(accountsProvider(false)).value ??
        const <AccountWithBalance>[];
    if (accounts.isEmpty) return const SizedBox.shrink();
    final hideBalances = ref.watch(
      preferencesProvider.select((p) => p.hideBalances),
    );

    // Taller when the text is larger, so a card never overflows. A credit card
    // has a limit bar under its name, so it needs more room.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final hasCard = accounts.any((item) => item.account.isCreditCard);

    return SizedBox(
      key: const ValueKey('wallet-strip'),
      height: (hasCard ? 132 : 80) * scale,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        itemCount: accounts.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) => SizedBox(
          width: walletCardWidth(MediaQuery.sizeOf(context).width),
          child: CardFlight(
            tag: 'account-${accounts[index].account.id}',
            child: AccountCard(
              account: accounts[index].account,
              balance: accounts[index].balance,
              hideBalance: hideBalances,
              // The strip has a fixed height, and the allowance is on the
              // account's page.
              showAllowance: false,
              onTap: () => context.push(
                AppRoutes.accountDetails(accounts[index].account.id),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
