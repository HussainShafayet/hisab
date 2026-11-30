import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/hero_gradient.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/core/widgets/show_archived_chip.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/domain/account_balance.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/accounts/presentation/providers/account_activity_providers.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_card.dart';
import 'package:hishab/features/accounts/presentation/widgets/activity_line.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_type_ui.dart';
import 'package:hishab/features/accounts/presentation/widgets/adjust_balance_dialog.dart';
import 'package:hishab/features/accounts/presentation/widgets/credit_card_tile.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// Every wallet as a card, with the total on top.
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider(_showArchived));

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Accounts')),
        actions: const [HelpButton('accounts')],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.newAccount),
        icon: const Icon(Icons.add),
        label: Text(tr('Add account')),
      ),
      body: accounts.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: '$error',
          onRetry: () => ref.invalidate(accountsProvider(_showArchived)),
        ),
        data: (list) => ListView(
          // Room below the last card so the add button never covers it.
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            if (list.isNotEmpty) arriving(0, _TotalCard(accounts: list)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: ShowArchivedChip(
                value: _showArchived,
                onChanged: (value) => setState(() => _showArchived = value),
              ),
            ),
            if (list.isEmpty)
              EmptyState(
                icon: Icons.account_balance_wallet_outlined,
                title: tr('No accounts yet'),
                message: tr('Add your cash, mobile banking and bank accounts.'),
                action: FilledButton(
                  onPressed: () => context.push(AppRoutes.newAccount),
                  child: Text(tr('Add account')),
                ),
              )
            else
              for (final (index, item) in list.indexed)
                arriving(
                  index + 1,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: _AccountCardTile(item: item),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// The total balance, big, with how much of it is in each kind of account.
class _TotalCard extends ConsumerWidget {
  const _TotalCard({required this.accounts});

  final List<AccountWithBalance> accounts;

  static const _white = Colors.white;
  static const _whiteSoft = Color(0xCCFFFFFF);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideBalances));
    final theme = Theme.of(context);
    final total = calculateTotalBalance(accounts);
    final byType = totalByAccountType(accounts);
    final counted = accounts
        .where((a) => a.account.includeInTotal && !a.account.isArchived)
        .length;

    return Container(
      key: const ValueKey('total-card'),
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: heroGradient(theme),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Total balance'),
            style: theme.textTheme.labelLarge?.copyWith(color: _whiteSoft),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: hidden
                ? Text(
                    hiddenAmountText,
                    key: const ValueKey('balance-hidden'),
                    style: theme.textTheme.displaySmall?.tabular.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _white,
                    ),
                  )
                : AnimatedAmount(
                    poisha: total,
                    textKey: const ValueKey('total-balance'),
                    style: theme.textTheme.displaySmall?.tabular.copyWith(
                      fontWeight: FontWeight.w700,
                      color: total < 0 ? const Color(0xFFFFE082) : _white,
                    ),
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            counted == 1
                ? tr('1 account included')
                : tr('{count} accounts included', {'count': counted}),
            style: theme.textTheme.bodySmall?.copyWith(color: _whiteSoft),
          ),
          if (byType.length > 1) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0x44FFFFFF)),
            const SizedBox(height: 12),
            if (!hidden) _ShareBar(byType: byType),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                for (final entry in byType.entries)
                  _TypeStat(
                    key: ValueKey('type-total-${entry.key.name}'),
                    icon: entry.key.icon,
                    label: entry.key.label,
                    amount: entry.value,
                    hidden: hidden,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// How the money is shared between the kinds of account: one bar, a slice for
/// each kind that holds something, as wide as its share.
class _ShareBar extends StatelessWidget {
  const _ShareBar({required this.byType});

  final Map<AccountType, int> byType;

  @override
  Widget build(BuildContext context) {
    final slices = [
      for (final entry in byType.entries)
        if (entry.value > 0) entry,
    ];
    if (slices.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        key: const ValueKey('share-bar'),
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 8,
          child: Row(
            children: [
              for (final entry in slices)
                Expanded(
                  flex: entry.value,
                  child: ColoredBox(
                    key: ValueKey('share-${entry.key.name}'),
                    color: Color.lerp(entry.key.color, Colors.white, 0.45)!,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeStat extends StatelessWidget {
  const _TypeStat({
    required this.icon,
    required this.label,
    required this.amount,
    this.hidden = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final int amount;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: const Color(0xCCFFFFFF)),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xCCFFFFFF),
                ),
              ),
              // A long amount shrinks instead of running off the card.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  hidden ? hiddenAmountText : formatPoisha(amount),
                  style: theme.textTheme.titleSmall?.tabular.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _AccountAction { edit, adjust, archive, restore }

/// One wallet card, with its menu: edit, adjust the balance, archive.
class _AccountCardTile extends ConsumerWidget {
  const _AccountCardTile({required this.item});

  final AccountWithBalance item;

  Account get _account => item.account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(creditCardsProvider);
    final status = _account.isCreditCard
        ? cards.where((c) => c.account.id == _account.id).firstOrNull
        : null;
    final card = AccountCard(
      key: ValueKey('account-card-${_account.id}'),
      account: _account,
      balance: item.balance,
      hideBalance: ref.watch(preferencesProvider.select((p) => p.hideBalances)),
      onTap: () => context.push(AppRoutes.accountDetails(_account.id)),
      trailing: PopupMenuButton<_AccountAction>(
        icon: const Icon(Icons.more_vert, color: Colors.white),
        onSelected: (action) => _onAction(context, ref, action),
        itemBuilder: (context) => [
          PopupMenuItem(value: _AccountAction.edit, child: Text(tr('Edit'))),
          PopupMenuItem(
            value: _AccountAction.adjust,
            // A card owes money, so there is nothing to count on it.
            child: Text(
              _account.isCreditCard
                  ? tr('Adjust balance')
                  : tr('Balance audit'),
            ),
          ),
          if (_account.isArchived)
            PopupMenuItem(
              value: _AccountAction.restore,
              child: Text(tr('Restore')),
            )
          else
            PopupMenuItem(
              value: _AccountAction.archive,
              child: Text(tr('Archive')),
            ),
        ],
      ),
    );
    final month = ActivityLine(
      activity: ref.watch(monthActivityProvider)[_account.id],
      hidden: ref.watch(preferencesProvider.select((p) => p.hideBalances)),
    );
    if (status == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [card, month],
      );
    }
    // A credit card also says when the bill is due, how much is left to
    // spend, and its dollars, right under it.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card,
        month,
        CreditCardDetails(
          card: status,
          today: ref.watch(clockProvider)(),
          onPay: () => context.push(
            AppRoutes.payCardBill(
              status.account.id,
              status.owed,
              usd: status.dollars.due,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _AccountAction action,
  ) async {
    switch (action) {
      case _AccountAction.edit:
        await context.push(AppRoutes.editAccount(_account.id));
      case _AccountAction.adjust:
        if (_account.isCreditCard) {
          await _adjust(context);
        } else {
          await context.push(AppRoutes.auditAccount(_account.id));
        }
      case _AccountAction.archive:
        await _archive(context, ref);
      case _AccountAction.restore:
        await _restore(context, ref);
    }
  }

  Future<void> _adjust(BuildContext context) async {
    final adjustment = await showDialog<BalanceAdjustment>(
      context: context,
      builder: (context) => AdjustBalanceDialog(item: item),
    );
    if (adjustment == null || !context.mounted) return;
    final args = {
      'amount': formatPoisha(adjustment.amount),
      'account': _account.name,
    };
    ScaffoldMessenger.of(context).showMessage(
      adjustment.type == TransactionType.income
          ? tr('Recorded {amount} income on {account}', args)
          : tr('Recorded {amount} expense on {account}', args),
    );
  }

  Future<void> _archive(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Archive "{name}"?', {'name': _account.name})),
        content: Text(
          tr(
            'It will be hidden from lists and left out of the total balance. '
            'Its transactions are kept, and you can restore it any time.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tr('Archive')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final repository = ref.read(accountsRepositoryProvider);
    await repository.archiveAccount(_account.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showMessage(
      tr('{name} archived', {'name': _account.name}),
      duration: undoDuration,
      action: SnackBarAction(
        label: tr('Undo'),
        onPressed: () => repository.restoreAccount(_account.id),
      ),
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(accountsRepositoryProvider).restoreAccount(_account.id);
    } on Object catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showError(describeError(e));
    }
  }
}
