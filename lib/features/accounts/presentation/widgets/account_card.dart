import 'package:flutter/material.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/amount_shift.dart';
import 'package:hishab/core/widgets/card_art.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/core/widgets/growing_bar.dart';
import 'package:hishab/core/widgets/press_sink.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/overdrawn.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_type_ui.dart';
import 'package:hishab/features/accounts/presentation/widgets/dollar_allowance_bar.dart';

/// An account as a colored wallet card: its name and kind on the left, its
/// balance on the right, and, when [balanceAfter] is given, what the balance
/// will be after the transaction being entered.
class AccountCard extends StatelessWidget {
  const AccountCard({
    required this.account,
    this.balance,
    this.balanceAfter,
    this.caption,
    this.selected = false,
    this.onTap,
    this.trailing,
    this.compact = false,
    this.stacked = false,
    this.slim = false,
    this.plain = false,
    this.hideBalance = false,
    this.showAllowance = true,
    this.footer,
    super.key,
  });

  final Account account;

  /// The balance now, in poisha. Left out while it is not known yet.
  final int? balance;

  /// The balance once the transaction is saved, in poisha.
  final int? balanceAfter;

  /// A small label above the name, like "From" or "To".
  final String? caption;

  /// Marks the card with a check, for a list where one is chosen.
  final bool selected;
  final VoidCallback? onTap;

  /// Replaces the check, for example a "change" arrow.
  final Widget? trailing;

  /// A slimmer card for a form: less padding, no kind under the name.
  final bool compact;

  /// The balance under the name instead of beside it, for a card that sits
  /// in half the width of the screen.
  final bool stacked;

  /// The least height, for the add form, where the card sits right under the
  /// amount so the keypad never covers it: a small badge, the name, the
  /// balance and "After this". No credit limit.
  final bool slim;

  /// A quiet card on the screen's own ground with the account's color on its
  /// icon, for the list on Accounts. Not for a credit card.
  final bool plain;

  /// Shows dots instead of the balance (Settings > Privacy).
  final bool hideBalance;

  /// Whether a card with a dollar allowance shows what is left of it. Off
  /// where the card has a fixed height (the strip on Home).
  final bool showAllowance;

  /// More about the account, inside the card, under everything else.
  final Widget? footer;

  static const _white = Colors.white;
  static const _whiteSoft = Palette.heroSoft;

  /// The drawing of its kind, in the corner of a colored card.
  Widget _art(BuildContext context, Widget child) =>
      // Not behind the line of what the balance becomes: it is all figures there.
      plain || balanceAfter != null
      ? child
      : ArtBackdrop(
          art: switch (account.type) {
            AccountType.cash => CardArt.notes,
            AccountType.mobileBanking => CardArt.phone,
            AccountType.bank => CardArt.bank,
            AccountType.card || AccountType.creditCard => CardArt.bankCard,
          },
          maxSize: 120,
          child: child,
        );

  /// A balance as the card writes it: a credit card says what is owed.
  int _shown(int balance) => account.isCreditCard ? balance.abs() : balance;

  /// What the balance becomes with the entry being written. It follows the
  /// typing.
  Widget _afterRow(ThemeData theme, int after) {
    final card = account.isCreditCard;
    final limit = account.creditLimit;
    final twoLimits = account.usdLimit != null && !account.hasDollarAllowance;
    final alarm = card
        ? limit != null && !twoLimits && -after > limit
        : after < 0;
    final now = balance;
    final afterStyle = theme.textTheme.titleMedium?.tabular.copyWith(
      color: alarm ? Palette.heroLow : _white,
      fontWeight: FontWeight.w700,
    );
    const warning = Icon(
      Icons.warning_amber_rounded,
      size: 16,
      color: Palette.heroLow,
    );
    final afterKey = ValueKey('balance-after-${account.id}');
    final change = now == null ? 0 : _shown(after) - _shown(now);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // The label may wrap: two cards side by side on a small phone, or big
        // letters, leave it little room.
        Flexible(
          flex: slim ? 2 : 3,
          child: Text(
            card ? tr('Owed after this') : tr('After this'),
            style: theme.textTheme.bodySmall?.copyWith(color: _whiteSoft),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: slim ? 5 : 3,
          child: hideBalance || now == null
              ? Text(
                  hideBalance ? hiddenAmountText : formatPoisha(_shown(after)),
                  key: afterKey,
                  style: afterStyle,
                )
              : slim
              ? AmountShift(
                  before: _shown(now),
                  after: _shown(after),
                  beforeKey: ValueKey('balance-${account.id}'),
                  afterKey: afterKey,
                  beforeStyle: theme.textTheme.bodyMedium?.tabular.copyWith(
                    color: _whiteSoft,
                  ),
                  afterStyle: afterStyle,
                  warning: alarm ? warning : null,
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (alarm)
                        warning
                      else if (change != 0)
                        Icon(
                          change > 0
                              ? Icons.arrow_upward
                              : Icons.arrow_downward,
                          size: 16,
                          color: _whiteSoft,
                        ),
                      const SizedBox(width: 4),
                      RollingAmount(
                        from: _shown(now),
                        poisha: _shown(after),
                        textKey: afterKey,
                        style: afterStyle,
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = account.isArchived
        ? Colors.blueGrey.shade600
        : account.type.color;
    final after = balanceAfter;
    final card = account.isCreditCard;
    // On the slim card the balance moves down, next to what it becomes.
    final shifting = slim && !hideBalance && balance != null && after != null;
    // A wallet below zero is marked; a card owes by design, so it is not.
    final low =
        balance != null &&
        isOverdrawn(AccountWithBalance(account: account, balance: balance!));
    final limit = account.creditLimit;
    // A dollar limit that is a credit line next to the taka one: the card then
    // shows both limits and no bar. An allowance leaves the taka limit whole.
    final twoLimits = account.usdLimit != null && !account.hasDollarAllowance;
    final tail =
        trailing ??
        (selected ? const Icon(Icons.check_circle, color: _white) : null);
    // "Cash" under an account called "Cash" says nothing.
    final notes = <String>[
      if (!compact &&
          !slim &&
          !plain &&
          account.name.trim().toLowerCase() != account.type.label.toLowerCase())
        account.type.label,
      if (account.isArchived) tr('Archived'),
      if (!account.includeInTotal) tr('Not in total'),
    ];

    final scheme = theme.colorScheme;
    final ink = plain ? scheme.onSurface : _white;
    final soft = plain ? scheme.onSurfaceVariant : _whiteSoft;
    final warn = plain ? context.financeColors.expense : Palette.heroLow;

    // A plain card names only what is unusual about a balance.
    final labelled = !plain || card || low;
    Widget balanceColumn(CrossAxisAlignment align, Alignment fit) => Column(
      crossAxisAlignment: align,
      children: [
        if (labelled)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (low) ...[
                Icon(Icons.warning_amber_rounded, size: 14, color: warn),
                const SizedBox(width: 2),
              ],
              Flexible(
                child: Text(
                  card
                      ? (balance! > 0 ? tr('In credit') : tr('Owed'))
                      : low
                      ? tr('Below zero')
                      : tr('Balance'),
                  key: ValueKey('balance-label-${account.id}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: low ? warn : soft,
                  ),
                ),
              ),
            ],
          ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: fit,
          child: Text(
            hideBalance
                ? hiddenAmountText
                : formatPoisha(card ? balance!.abs() : balance!),
            key: ValueKey('balance-${account.id}'),
            style: theme.textTheme.titleMedium?.tabular.copyWith(
              color: low ? warn : ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    return Semantics(
      button: onTap != null,
      selected: selected,
      child: PressSink(
        enabled: onTap != null,
        child: Material(
          color: Colors.transparent,
          borderRadius: Corners.card,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(plain ? 20 : 16),
              color: plain ? scheme.surfaceContainerLow : null,
              border: plain ? Border.all(color: scheme.outlineVariant) : null,
              gradient: plain
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [base, Color.lerp(base, Colors.black, 0.35)!],
                    ),
            ),
            child: InkWell(
              onTap: onTap,
              child: _art(
                context,
                Padding(
                  padding: slim
                      ? const EdgeInsets.fromLTRB(12, 6, 8, 6)
                      : compact
                      ? const EdgeInsets.fromLTRB(14, 8, 14, 8)
                      : const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (caption != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            caption!,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: _whiteSoft,
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          if (plain)
                            _SquareBadge(icon: account.type.icon, color: base)
                          else
                            _Badge(
                              icon: account.type.icon,
                              radius: slim ? 14 : 20,
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  account.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (notes.isNotEmpty)
                                  Text(
                                    notes.join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: soft,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (shifting) ...[
                            const SizedBox(width: 8),
                            _ChangePill(
                              change: _shown(after) - _shown(balance!),
                            ),
                          ] else if (balance != null && !stacked) ...[
                            const SizedBox(width: 8),
                            // Half of the row, whatever the card's width (a card can
                            // sit in a narrow place): a long amount shrinks to fit.
                            Expanded(
                              child: balanceColumn(
                                CrossAxisAlignment.end,
                                Alignment.centerRight,
                              ),
                            ),
                          ],
                          if (tail != null) ...[const SizedBox(width: 8), tail],
                        ],
                      ),
                      if (stacked && balance != null) ...[
                        const SizedBox(height: 8),
                        balanceColumn(
                          CrossAxisAlignment.start,
                          Alignment.centerLeft,
                        ),
                      ],
                      if (!slim && !hideBalance && card && twoLimits) ...[
                        const SizedBox(height: 8),
                        Text(
                          limit == null
                              ? tr('Limit {amount}', {
                                  'amount': formatUsd(account.usdLimit!),
                                })
                              : tr('Limits {taka} and {usd}', {
                                  'taka': formatPoisha(limit),
                                  'usd': formatUsd(account.usdLimit!),
                                }),
                          key: ValueKey('card-limits-${account.id}'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: soft,
                          ),
                        ),
                      ] else if (!slim &&
                          !hideBalance &&
                          card &&
                          limit != null &&
                          balance != null) ...[
                        const SizedBox(height: 12),
                        _LimitBar(
                          owed: balance! < 0 ? -balance! : 0,
                          limit: limit,
                          plain: plain,
                        ),
                      ],
                      if (!slim &&
                          !hideBalance &&
                          showAllowance &&
                          account.hasDollarAllowance) ...[
                        const SizedBox(height: 12),
                        DollarAllowanceBar(account: account, plain: plain),
                      ],
                      ?footer,
                      if (after != null) ...[
                        if (slim)
                          const SizedBox(height: 2)
                        else ...[
                          const SizedBox(height: 8),
                          const Divider(height: 1, color: Palette.heroLine),
                          const SizedBox(height: 8),
                        ],
                        _afterRow(theme, after),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How much the entry being written changes the balance, on the slim card.
class _ChangePill extends StatelessWidget {
  const _ChangePill({required this.change});

  /// In poisha; nothing shows when it is zero.
  final int change;

  @override
  Widget build(BuildContext context) {
    if (change == 0) return const SizedBox.shrink();
    return Expanded(
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Palette.heroTrack,
            borderRadius: Corners.small,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${change > 0 ? '+' : ''}${formatPoisha(change)}',
                key: const ValueKey('balance-change'),
                style: Theme.of(context).textTheme.labelLarge?.tabular
                    .copyWith(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, this.radius = 20});

  final IconData icon;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: Palette.heroTrack,
      child: Icon(icon, color: Colors.white, size: radius < 20 ? 18 : null),
    );
  }
}

/// The icon of a plain card, on the account's color.
class _SquareBadge extends StatelessWidget {
  const _SquareBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlossBadge(
      color: color,
      radius: 22,
      square: true,
      ink: Colors.white,
      child: Icon(icon),
    );
  }
}

/// How much of a credit card's limit is used, with what is still available.
class _LimitBar extends StatelessWidget {
  const _LimitBar({
    required this.owed,
    required this.limit,
    this.plain = false,
  });

  final int owed;
  final int limit;

  /// On the screen's own ground instead of a colored card.
  final bool plain;

  static const _amber = Palette.heroLow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final over = owed > limit;
    final left = limit - owed;
    final warn = plain ? context.financeColors.expense : _amber;
    final style = theme.textTheme.bodySmall?.copyWith(
      color: over
          ? warn
          : plain
          ? theme.colorScheme.onSurfaceVariant
          : Palette.heroSoft,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GrowingBar(
          value: (owed / limit).clamp(0.0, 1.0),
          minHeight: 5,
          color: over
              ? warn
              : plain
              ? context.financeColors.warning
              : Colors.white,
          backgroundColor: plain
              ? theme.colorScheme.surfaceContainerHighest
              : Palette.heroTrack,
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                over
                    ? tr('Over the limit by {amount}', {
                        'amount': formatPoisha(-left),
                      })
                    : tr('{amount} left to spend', {
                        'amount': formatPoisha(left),
                      }),
                key: const ValueKey('limit-left'),
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: Text(
                tr('Limit {amount}', {'amount': formatPoisha(limit)}),
                style: style,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
