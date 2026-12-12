import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/accounts/domain/card_dollar_history.dart';
import 'package:hishab/features/accounts/domain/credit_card.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:intl/intl.dart';

/// On the page of a credit card with dollars: how its dollars add up (limit,
/// spent, refunded, cleared by bills, still due, left) and every entry with
/// dollars, with the dollars still due after each one. A refund or payment that
/// cleared more than was due is marked, since that is what makes the dollars
/// due less than the dollars spent.
class CardDollarTracking extends ConsumerStatefulWidget {
  const CardDollarTracking({required this.card, super.key});

  final CreditCardStatus card;

  @override
  ConsumerState<CardDollarTracking> createState() => _CardDollarTrackingState();
}

class _CardDollarTrackingState extends ConsumerState<CardDollarTracking> {
  /// The entries shown before "Show all".
  static const _few = 6;

  bool _all = false;

  static String _day(DateTime date) =>
      localizeDigits(DateFormat('d MMM yyyy').format(date));

  String _kind(CardDollarKind kind) => switch (kind) {
    CardDollarKind.spent => tr('Spent'),
    CardDollarKind.refunded => tr('Refund'),
    CardDollarKind.paid => tr('Bill payment'),
  };

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final steps = cardDollarSteps(
      ref.watch(cardDollarHistoryProvider(card.account.id)).value ?? const [],
    ).reversed.toList();
    final shown = _all ? steps : steps.take(_few).toList();
    final dollars = card.dollars;
    final left = card.usdLeft;

    Widget row(
      String label,
      String value, {
      String? key,
      bool strong = false,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          ),
          Text(
            value,
            key: key == null ? null : ValueKey(key),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        key: const ValueKey('card-dollar-tracking'),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Dollar tracking'),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              if (card.hasDollarLimit)
                row(
                  tr('Dollar limit'),
                  formatUsd(card.usdLimit!),
                  key: 'dollars-limit',
                ),
              row(tr('Spent'), formatUsd(dollars.spent), key: 'dollars-spent'),
              row(
                tr('Refunded'),
                formatUsd(dollars.refunded),
                key: 'dollars-refunded',
              ),
              row(
                tr('Cleared by bills'),
                formatUsd(dollars.settled),
                key: 'dollars-cleared',
              ),
              row(
                tr('Still due'),
                formatUsd(dollars.due),
                key: 'dollars-due',
                strong: true,
              ),
              if (left != null)
                row(
                  tr('Left in dollars'),
                  formatUsd(left),
                  key: 'dollars-left',
                ),
              const SizedBox(height: 4),
              Text(
                tr(
                  'Still due is what was spent, less refunds and what bills cleared.',
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
              if (steps.isNotEmpty) ...[
                const Divider(height: 24),
                Text(
                  tr('Entries with dollars'),
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                for (final step in shown)
                  InkWell(
                    key: ValueKey('dollar-entry-${step.entry.id}'),
                    onTap: () =>
                        context.push(AppRoutes.editTransaction(step.entry.id)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${_day(step.entry.date)} · '
                                  '${_kind(step.entry.kind)}',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              Text(
                                '${step.entry.kind == CardDollarKind.spent ? '' : '−'}'
                                '${formatUsd(step.entry.cents)}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            tr('{taka} · still due {amount}', {
                              'taka': formatPoisha(step.entry.poisha),
                              'amount': formatUsd(step.dueAfter),
                            }),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: muted,
                            ),
                          ),
                          if (step.extra > 0)
                            Text(
                              tr(
                                'Cleared {amount} more than was due. It '
                                'counts for the spending after it.',
                                {'amount': formatUsd(step.extra)},
                              ),
                              key: ValueKey('dollar-extra-${step.entry.id}'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: context.financeColors.warning,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (steps.length > _few)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const ValueKey('dollar-entries-toggle'),
                      onPressed: () => setState(() => _all = !_all),
                      child: Text(_all ? tr('Show fewer') : tr('Show all')),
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
