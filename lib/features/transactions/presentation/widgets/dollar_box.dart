import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/rate_credit.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// The dollars behind an entry: the field, today's rate, and what is left of
/// the account's dollar allowance.
class DollarBox extends StatelessWidget {
  const DollarBox({
    required this.controller,
    required this.focusNode,
    required this.type,
    required this.account,
    required this.amount,
    required this.fetchingRate,
    required this.rateNote,
    required this.allowanceAfter,
    required this.onChanged,
    required this.onClose,
    required this.onUseRate,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final TransactionType type;

  /// The account the dollars are written for.
  final Account? account;

  /// The taka of the entry, in poisha, or null while there is none.
  final int? amount;
  final bool fetchingRate;

  /// What fetching the rate said.
  final String? rateNote;

  /// What the dollar allowance would be after this entry, in cents, or null
  /// when there is nothing to say.
  final int? allowanceAfter;
  final VoidCallback onChanged;
  final VoidCallback onClose;
  final VoidCallback onUseRate;

  /// The label and hint of the field, by what is being entered.
  ({String label, String? hint}) get _texts {
    final account = this.account;
    final amount = this.amount;
    final creditLine =
        account != null && account.isCreditCard && !account.hasDollarAllowance;
    switch (type) {
      case TransactionType.income:
        return (
          label: tr('Refunded in dollars (optional)'),
          hint: creditLine
              ? tr('Lowers the dollars you owe on the card.')
              : account != null && account.hasDollarAllowance
              ? tr('Gives the dollars back to the allowance.')
              : null,
        );
      case TransactionType.transfer:
        return (
          label: tr('Dollars this payment clears (optional)'),
          hint: tr('Lowers the dollars you owe on the card.'),
        );
      case TransactionType.expense:
        final usd = parseTakaToPoisha(controller.text);
        final rate = amount == null || usd == null || usd <= 0
            ? null
            : amount / usd;
        return (
          label: tr('Spent in dollars (optional)'),
          hint: rate == null
              ? tr('The taka above stays what the bank charges.')
              : tr('About {rate} for each dollar.', {
                  'rate': localizeDigits('৳${rate.toStringAsFixed(2)}'),
                }),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = _texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        MoneyFormField(
          key: const ValueKey('usd-field'),
          controller: controller,
          focusNode: focusNode,
          label: texts.label,
          prefix: '\$ ',
          isRequired: false,
          onChanged: (_) => onChanged(),
          helperText: texts.hint,
          suffixIcon: IconButton(
            key: const ValueKey('usd-close'),
            tooltip: tr('Remove the dollars'),
            icon: const Icon(Icons.close),
            onPressed: onClose,
          ),
        ),
        if (type == TransactionType.expense)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('usd-rate'),
              onPressed: fetchingRate ? null : onUseRate,
              icon: fetchingRate
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_download_outlined, size: 18),
              label: Text(tr('Use today\'s rate')),
            ),
          ),
        if (rateNote != null && type == TransactionType.expense) ...[
          Text(
            rateNote!,
            key: const ValueKey('usd-rate-note'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const RateCredit(),
        ],
        if (allowanceAfter case final after?)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              after < 0
                  ? tr('Over the dollar allowance by {amount}', {
                      'amount': formatUsd(-after),
                    })
                  : tr('Dollars left after this: {amount}', {
                      'amount': formatUsd(after),
                    }),
              key: const ValueKey('usd-allowance-after'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: after < 0
                    ? context.financeColors.expense
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
