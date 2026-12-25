import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/features/backup/data/csv_import_repository.dart';

/// The last step: what was done.
class ImportDoneStep extends StatelessWidget {
  const ImportDoneStep({required this.result, this.onUndo, super.key});

  final ImportResult result;

  /// Takes the import back. Null hides the button.
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget line(String text) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(text, textAlign: TextAlign.center),
    );

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(
          Icons.check_circle_outline,
          size: 64,
          color: context.financeColors.income,
        ),
        const SizedBox(height: 16),
        Text(
          tr('Imported {transactions}', {
            'transactions': plural(
              result.imported,
              '1 transaction',
              '{n} transactions',
            ),
          }),
          key: const ValueKey('import-result'),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (result.accountsCreated > 0)
          line(
            tr('Created {accounts}', {
              'accounts': plural(
                result.accountsCreated,
                '1 account',
                '{n} accounts',
              ),
            }),
          ),
        if (result.categoriesCreated > 0)
          line(
            tr('Created {categories}', {
              'categories': plural(
                result.categoriesCreated,
                '1 category',
                '{n} categories',
              ),
            }),
          ),
        if (result.duplicates > 0)
          line(
            tr('{rows} skipped, already in the app', {
              'rows': plural(result.duplicates, '1 row', '{n} rows'),
            }),
          ),
        if (result.errors > 0)
          line(
            tr('{rows} skipped, could not be read', {
              'rows': plural(result.errors, '1 row', '{n} rows'),
            }),
          ),
        if (onUndo != null && result.batchId != null) ...[
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              key: const ValueKey('undo-import'),
              onPressed: onUndo,
              icon: const Icon(Icons.undo),
              label: Text(tr('Undo this import')),
            ),
          ),
        ],
      ],
    );
  }
}
