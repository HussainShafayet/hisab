import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/reports/domain/account_total.dart';
import 'package:hishab/features/reports/presentation/report_links.dart';
import 'package:hishab/features/reports/presentation/widgets/report_card_title.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/hidden_income.dart';

/// Income and expense of each account in the period.
class AccountBreakdownCard extends ConsumerWidget {
  const AccountBreakdownCard({required this.accounts, this.range, super.key});

  /// The period, so a tap on an account can list its entries.
  final DateRange? range;

  /// The busiest first.
  final List<AccountTotal> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomeHidden = ref.watch(incomeHiddenProvider);
    final theme = Theme.of(context);
    final colors = context.financeColors;

    return Card(
      key: const ValueKey('account-breakdown'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportCardTitle(tr('By account')),
            const SizedBox(height: 8),
            if (accounts.isEmpty)
              Text(
                tr('No income or expense in this period.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            for (final account in accounts)
              InkWell(
                key: ValueKey('account-total-${account.accountId}'),
                onTap: range == null
                    ? null
                    : () => ReportLinks.account(
                        context,
                        accountId: account.accountId,
                        name: account.name,
                        range: range!,
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          account.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (account.income > 0)
                              incomeHidden
                                  ? HiddenIncome(
                                      style: theme.textTheme.bodySmall?.tabular
                                          .copyWith(color: colors.income),
                                    )
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '+${formatPoisha(account.income)}',
                                        style: theme
                                            .textTheme
                                            .bodySmall
                                            ?.tabular
                                            .copyWith(color: colors.income),
                                      ),
                                    ),
                            if (account.expense > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  formatPoisha(-account.expense),
                                  style: theme.textTheme.bodySmall?.tabular
                                      .copyWith(color: colors.expense),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (range != null)
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
