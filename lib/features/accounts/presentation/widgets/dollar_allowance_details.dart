import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:intl/intl.dart';

/// On the account page of a card with a dollar allowance: what is used, what is
/// left, the period it is counted in, and when it starts again.
class DollarAllowanceDetails extends ConsumerWidget {
  const DollarAllowanceDetails({
    required this.account,
    required this.today,
    super.key,
  });

  final Account account;
  final DateTime today;

  static String _day(DateTime date) =>
      localizeDigits(DateFormat('d MMM yyyy').format(date));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowance = ref.watch(dollarAllowancesProvider)[account.id];
    if (allowance == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final period = allowance.period;
    final days = allowance.daysUntilReset(today);

    Widget row(String label, String value, {Color? color, Key? key}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            key: key,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        key: const ValueKey('dollar-allowance-details'),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Dollar allowance'),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              row(
                tr('Allowance'),
                formatUsd(allowance.limit),
                key: const ValueKey('allowance-limit'),
              ),
              row(
                tr('Used'),
                formatUsd(allowance.used),
                key: const ValueKey('allowance-used'),
              ),
              row(
                allowance.isOver ? tr('Over by') : tr('Left'),
                formatUsd(allowance.isOver ? -allowance.left : allowance.left),
                color: allowance.isOver ? context.financeColors.expense : null,
                key: const ValueKey('allowance-left'),
              ),
              if (period != null)
                row(
                  tr('This period'),
                  tr('{from} to {to}', {
                    'from': _day(period.start),
                    'to': _day(period.end.subtract(const Duration(days: 1))),
                  }),
                  key: const ValueKey('allowance-period'),
                )
              else
                row(
                  tr('Starts again'),
                  tr('Never'),
                  key: const ValueKey('allowance-period'),
                ),
              if (days != null)
                row(
                  tr('Starts again'),
                  days <= 0
                      ? tr('Today')
                      : plural(days, 'In 1 day', 'In {n} days'),
                  key: const ValueKey('allowance-days'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
