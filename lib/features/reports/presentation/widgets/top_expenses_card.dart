import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/features/reports/presentation/widgets/report_card_title.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/presentation/widgets/transaction_tile.dart';

/// The biggest single expenses of the period.
class TopExpensesCard extends StatelessWidget {
  const TopExpensesCard({required this.items, super.key});

  /// Biggest first.
  final List<TransactionItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      key: const ValueKey('top-expenses'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: ReportCardTitle(tr('Top expenses')),
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Text(
                tr('No expenses in this period.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final item in items)
              TransactionTile(
                key: ValueKey('top-${item.id}'),
                item: item,
                showDate: true,
                onTap: () => context.push(AppRoutes.editTransaction(item.id)),
              ),
        ],
      ),
    );
  }
}
