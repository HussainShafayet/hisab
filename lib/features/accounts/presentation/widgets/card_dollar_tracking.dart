import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/features/accounts/domain/card_dollar_history.dart';
import 'package:hishab/features/accounts/domain/credit_card.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:intl/intl.dart';

/// On the page of a credit card with dollars: the dollars due and left in one
/// line, and a way to match the due with the bank's figure. *Details* shows how
/// they add up (limit, spent, refunded, cleared by bills) and every entry with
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

  /// Narrow enough for both buttons to share a row on a small phone.
  static final _compact = TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 8),
  );

  bool _open = false;
  bool _all = false;

  static String _day(DateTime date) =>
      localizeDigits(DateFormat('d MMM yyyy').format(date));

  String _kind(CardDollarKind kind) => switch (kind) {
    CardDollarKind.spent => tr('Spent'),
    CardDollarKind.refunded => tr('Refund'),
    CardDollarKind.paid => tr('Bill payment'),
    CardDollarKind.matched => tr('Matched with the bank'),
  };

  Future<void> _match() async {
    final card = widget.card;
    final answer = await showDialog<_BankAnswer>(
      context: context,
      builder: (_) => _BankDueDialog(matched: card.dollars.match != null),
    );
    if (answer == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final repository = ref.read(accountsRepositoryProvider);
      final due = answer.due;
      if (due == null) {
        await repository.removeCardDollarMatch(card.account.id);
      } else {
        await repository.matchCardDollars(
          card.account.id,
          due: due,
          at: ref.read(clockProvider)(),
        );
      }
    } on Object catch (error) {
      messenger.showError(describeError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final small = theme.textTheme.bodySmall?.copyWith(color: muted);
    final dollars = card.dollars;
    final left = card.usdLeft;
    final due = formatUsd(dollars.due);
    final summary = switch (left) {
      null => tr('{due} due', {'due': due}),
      < 0 => tr('{due} due · {amount} over the limit', {
        'due': due,
        'amount': formatUsd(-left),
      }),
      _ => tr('{due} due · {amount} left', {
        'due': due,
        'amount': formatUsd(left),
      }),
    };

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        key: const ValueKey('card-dollar-tracking'),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
              Text(
                summary,
                key: const ValueKey('dollars-summary'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (dollars.match case final match?)
                Text(
                  tr('Matched with the bank on {date}.', {
                    'date': _day(match.at),
                  }),
                  key: const ValueKey('dollars-matched'),
                  style: small,
                ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    key: const ValueKey('dollars-match'),
                    style: _compact,
                    onPressed: _match,
                    icon: const Icon(Icons.account_balance_outlined, size: 18),
                    label: Text(tr('Match with the bank')),
                  ),
                  TextButton.icon(
                    key: const ValueKey('dollars-details'),
                    style: _compact,
                    onPressed: () => setState(() => _open = !_open),
                    icon: Icon(
                      _open ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                    ),
                    label: Text(tr('Details')),
                  ),
                ],
              ),
              if (_open) ..._details(context),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _details(BuildContext context) {
    final card = widget.card;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final dollars = card.dollars;
    final left = card.usdLeft;
    final steps = cardDollarSteps(
      ref.watch(cardDollarHistoryProvider(card.account.id)).value ?? const [],
      match: dollars.match,
    ).reversed.toList();
    final shown = _all ? steps : steps.take(_few).toList();

    Widget row(
      String label,
      String value, {
      required String key,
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
            key: ValueKey(key),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return [
      const Divider(height: 16),
      if (card.hasDollarLimit)
        row(
          tr('Dollar limit'),
          formatUsd(card.usdLimit!),
          key: 'dollars-limit',
        ),
      row(tr('Spent'), formatUsd(dollars.spent), key: 'dollars-spent'),
      if (dollars.refunded > 0)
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
        row(tr('Left in dollars'), formatUsd(left), key: 'dollars-left'),
      const SizedBox(height: 4),
      Text(
        dollars.match == null
            ? tr(
                'Still due is what was spent, less refunds and what bills cleared.',
              )
            : tr(
                'Still due is what the bank said, plus what was spent after that, less what was refunded or cleared after it.',
              ),
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
      ),
      if (steps.isNotEmpty) ...[
        const Divider(height: 24),
        Text(tr('Entries with dollars'), style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        for (final step in shown) _entry(context, step),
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
      const SizedBox(height: 8),
    ];
  }

  Widget _entry(BuildContext context, CardDollarStep step) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final entry = step.entry;
    final isMatch = entry.kind == CardDollarKind.matched;
    final isCleared = !isMatch && entry.kind != CardDollarKind.spent;
    // Part of the bank's figure: what was due back then no longer counts.
    final match = widget.card.dollars.match;
    final inBank = !isMatch && match != null && !entry.date.isAfter(match.at);
    return InkWell(
      key: ValueKey(isMatch ? 'dollar-match-step' : 'dollar-entry-${entry.id}'),
      onTap: isMatch
          ? _match
          : () => context.push(AppRoutes.editTransaction(entry.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_day(entry.date)} · ${_kind(entry.kind)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                Text(
                  '${isCleared ? '−' : ''}${formatUsd(entry.cents)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (!isMatch)
              Text(
                inBank
                    ? formatPoisha(entry.poisha)
                    : tr('{taka} · still due {amount}', {
                        'taka': formatPoisha(entry.poisha),
                        'amount': formatUsd(step.dueAfter),
                      }),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            if (step.extra > 0 && !inBank)
              Text(
                tr(
                  'Cleared {amount} more than was due. It counts for the '
                  'spending after it.',
                  {'amount': formatUsd(step.extra)},
                ),
                key: ValueKey('dollar-extra-${entry.id}'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.financeColors.warning,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What the dialog answers: the dollar due at the bank in US cents, or null to
/// remove the match.
typedef _BankAnswer = ({int? due});

/// Asks for the dollar due the bank shows.
class _BankDueDialog extends StatefulWidget {
  const _BankDueDialog({required this.matched});

  /// The card is matched already, so the match can be removed.
  final bool matched;

  @override
  State<_BankDueDialog> createState() => _BankDueDialogState();
}

class _BankDueDialogState extends State<_BankDueDialog> {
  final _due = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _due.dispose();
    super.dispose();
  }

  void _save() {
    final due = parseTakaToPoisha(_due.text);
    if (due == null || due < 0) {
      setState(
        () => _error = tr('Type the dollar due. Type 0 if nothing is due.'),
      );
      return;
    }
    Navigator.of(context).pop<_BankAnswer>((due: due));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(tr('Match with the bank')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'Type the dollar due your bank shows now. Everything dated up to now counts as part of it; later entries are added to it.',
            ),
          ),
          const SizedBox(height: 16),
          MoneyFormField(
            key: const ValueKey('bank-due'),
            controller: _due,
            label: tr('Dollar due at the bank'),
            prefix: '\$ ',
            isRequired: false,
            autofocus: true,
            onChanged: (_) => setState(() => _error = null),
          ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                error,
                key: const ValueKey('bank-due-error'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
        ],
      ),
      actions: [
        if (widget.matched)
          TextButton(
            key: const ValueKey('bank-match-remove'),
            onPressed: () =>
                Navigator.of(context).pop<_BankAnswer>((due: null)),
            child: Text(tr('Remove the match')),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          key: const ValueKey('bank-match-save'),
          onPressed: _save,
          child: Text(tr('Save')),
        ),
      ],
    );
  }
}
