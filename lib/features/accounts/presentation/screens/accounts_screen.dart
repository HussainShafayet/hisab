import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/card_flight.dart';
import 'package:hishab/core/widgets/scroll_aware_fab.dart';
import 'package:hishab/core/widgets/wide_columns.dart';
import 'package:hishab/features/accounts/domain/balance_audit.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/widgets/hero_panel.dart';
import 'package:hishab/features/accounts/presentation/screens/account_detail_screen.dart';
import 'package:hishab/features/accounts/presentation/providers/balance_audit_providers.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/hero_gradient.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/card_art.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/core/widgets/section_header.dart';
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

    return ScrollAwareFabScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Accounts')),
          actions: const [HelpButton('accounts')],
        ),
        floatingActionButton: ScrollAwareFab(
          child: FloatingActionButton.extended(
            onPressed: () => context.push(AppRoutes.newAccount),
            icon: const Icon(Icons.add),
            label: Text(tr('Add account')),
          ),
        ),
        body: accounts.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            message: '$error',
            onRetry: () => ref.invalidate(accountsProvider(_showArchived)),
          ),
          data: (list) => WideColumns(
            lead: [
              if (list.isNotEmpty) arriving(0, _TotalCard(accounts: list)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: ShowArchivedChip(
                  value: _showArchived,
                  onChanged: (value) => setState(() => _showArchived = value),
                ),
              ),
            ],
            body: [
              if (list.isEmpty)
                EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: tr('No accounts yet'),
                  message: tr(
                    'Add your cash, mobile banking and bank accounts.',
                  ),
                  action: FilledButton(
                    onPressed: () => context.push(AppRoutes.newAccount),
                    child: Text(tr('Add account')),
                  ),
                )
              else ...[
                ..._group(
                  tr('Your wallets'),
                  [
                    for (final item in list)
                      if (!item.account.isCreditCard) item,
                  ],
                  from: 1,
                  canMove:
                      list
                          .where(
                            (a) =>
                                !a.account.isCreditCard &&
                                !a.account.isArchived,
                          )
                          .length >
                      1,
                ),
                ..._group(tr('Cards'), [
                  for (final item in list)
                    if (item.account.isCreditCard) item,
                ], from: list.length),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// One kind of account under its heading; nothing when there is none.
  List<Widget> _group(
    String title,
    List<AccountWithBalance> items, {
    required int from,
    bool canMove = false,
  }) => [
    if (items.isNotEmpty)
      SectionHeader(
        title,
        actionLabel: canMove ? tr('Move money') : null,
        actionKey: const ValueKey('move-money'),
        onAction: () => context.push(AppRoutes.moveMoney),
      ),
    for (final (index, item) in items.indexed)
      arriving(
        from + index,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _AccountCardTile(item: item),
        ),
      ),
  ];
}

/// A count older than this asks to be done again.
const _staleCountDays = 14;

/// When the money of an account was last counted; after two weeks it stands
/// out, with a button to count again.
class _LastCount extends ConsumerWidget {
  const _LastCount({required this.account, required this.audit});

  final Account account;
  final BalanceAudit audit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final now = ref.watchNow();
    final days = daysBetween(audit.at, now);
    final stale = !account.isArchived && days > _staleCountDays;
    final matched = !stale && audit.matched;
    final color = stale
        ? colors.warning
        : matched
        ? colors.income
        : theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        if (matched) ...[
          Icon(Icons.check, size: 16, color: color),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: Text(
            stale
                ? tr('Not counted for {n} days', {'n': days})
                : lastCheckedText(audit, now),
            key: ValueKey('card-checked-${account.id}'),
            style: theme.textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
        if (stale)
          FilledButton(
            key: ValueKey('card-count-${account.id}'),
            style: FilledButton.styleFrom(
              backgroundColor: Palette.pill,
              foregroundColor: Palette.onPill,
            ),
            onPressed: () => context.push(AppRoutes.auditAccount(account.id)),
            child: Text(tr('Count')),
          ),
      ],
    );
  }
}

/// The total balance, big, with how much of it is in each kind of account.
class _TotalCard extends ConsumerWidget {
  const _TotalCard({required this.accounts});

  final List<AccountWithBalance> accounts;

  static const _white = Colors.white;
  static const _whiteSoft = Palette.heroSoft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideBalances));
    final theme = Theme.of(context);
    final total = calculateTotalBalance(accounts);
    final byType = totalByAccountType(accounts);
    final counted = accounts
        .where((a) => a.account.includeInTotal && !a.account.isArchived)
        .length;

    // What came into the counted accounts this month, less what left them.
    final activity = ref.watch(monthActivityProvider);
    var change = 0;
    for (final item in accounts) {
      if (!item.account.includeInTotal || item.account.isArchived) continue;
      final month = activity[item.account.id];
      if (month != null) change += month.inflow - month.outflow;
    }

    return Container(
      key: const ValueKey('total-card'),
      margin: const EdgeInsets.all(16),
      decoration: heroDecoration(theme),
      clipBehavior: Clip.antiAlias,
      child: ArtBackdrop(
        art: CardArt.wallet,
        atTop: true,
        sheen: true,
        child: Padding(
          padding: const EdgeInsets.all(20),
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
                          color: total < 0 ? Palette.heroLow : _white,
                        ),
                      ),
              ),
              if (!hidden && change != 0) ...[
                const SizedBox(height: 4),
                HeroChip(
                  Text(
                    change > 0
                        ? tr('+{amount} this month', {
                            'amount': formatPoisha(change),
                          })
                        : tr('{amount} this month', {
                            'amount': formatPoisha(change),
                          }),
                    key: const ValueKey('total-change'),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: change > 0 ? Palette.onPillGood : Palette.onPill,
                    ),
                  ),
                  // Green when the month added, as in the design.
                  background: change > 0 ? heroIncome : heroAmber,
                ),
              ],
              const SizedBox(height: 4),
              Text(
                counted == 1
                    ? tr('1 account included')
                    : tr('{count} accounts included', {'count': counted}),
                style: theme.textTheme.bodySmall?.copyWith(color: _whiteSoft),
              ),
              if (byType.length > 1) ...[
                const SizedBox(height: 12),
                if (!hidden) _ShareBar(byType: byType),
                LayoutBuilder(
                  builder: (context, box) => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in byType.entries)
                        SizedBox(
                          width: (box.maxWidth - 16) / 3,
                          child: _TypeStat(
                            key: ValueKey('type-total-${entry.key.name}'),
                            label: entry.key.label,
                            amount: entry.value,
                            color: _onHero(entry.key),
                            hidden: hidden,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A kind's color, light enough to read on the teal card.
Color _onHero(AccountType type) => Color.lerp(type.color, Colors.white, 0.55)!;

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
        borderRadius: Corners.tiny,
        child: SizedBox(
          height: 12,
          child: Row(
            children: [
              for (final (index, entry) in slices.indexed) ...[
                if (index > 0) const SizedBox(width: 4),
                Expanded(
                  flex: entry.value,
                  child: ColoredBox(
                    key: ValueKey('share-${entry.key.name}'),
                    color: _onHero(entry.key),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeStat extends StatelessWidget {
  const _TypeStat({
    required this.label,
    required this.amount,
    required this.color,
    this.hidden = false,
    super.key,
  });

  final String label;
  final int amount;
  final Color color;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(color: heroSoft),
          ),
          // A long amount shrinks instead of running off the card.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              hidden ? hiddenAmountText : formatPoisha(amount),
              style: theme.textTheme.titleSmall?.tabular.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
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
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideBalances));
    final audit = ref
        .watch(balanceAuditsProvider(_account.id))
        .value
        ?.firstOrNull;
    // A credit card says when the bill is due, how much is left to spend and
    // its dollars. A wallet says when its money was last counted, or else what
    // came and went this month.
    final Widget footer = status != null
        ? CreditCardDetails(
            card: status,
            today: ref.watchNow(),
            onPay: () => context.push(
              AppRoutes.payCardBill(
                status.account.id,
                status.owed,
                usd: status.dollarsToPay,
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.only(left: 52),
            child: audit != null
                ? _LastCount(account: _account, audit: audit)
                : ActivityLine(
                    activity: ref.watch(monthActivityProvider)[_account.id],
                    hidden: hidden,
                  ),
          );
    return CardFlight(
      tag: 'account-${_account.id}',
      child: AccountCard(
        key: ValueKey('account-card-${_account.id}'),
        account: _account,
        balance: item.balance,
        hideBalance: hidden,
        plain: true,
        footer: footer,
        onTap: () => context.push(AppRoutes.accountDetails(_account.id)),
        trailing: PopupMenuButton<_AccountAction>(
          icon: Icon(
            Icons.more_vert,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          onSelected: (action) => _onAction(context, ref, action),
          itemBuilder: (context) => [
            PopupMenuItem(value: _AccountAction.edit, child: Text(tr('Edit'))),
            PopupMenuItem(
              value: _AccountAction.adjust,
              // A card owes money, so there is nothing to count on it.
              child: Text(
                _account.isCreditCard
                    ? tr('Adjust balance')
                    : tr('Check the balance'),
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
      ),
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

  /// Archives at once, with no question: its transactions are kept, and the
  /// message has an Undo that brings it back.
  Future<void> _archive(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(accountsRepositoryProvider);
    try {
      await repository.archiveAccount(_account.id);
    } on Object catch (e) {
      messenger.showError(describeError(e));
      return;
    }
    messenger.showMessage(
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
