import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';

/// The first step: choose the file.
class ImportChooseStep extends StatelessWidget {
  const ImportChooseStep({required this.error, super.key});

  /// Why the last file could not be used, if it could not.
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(
          Icons.upload_file_outlined,
          size: 64,
          color: theme.colorScheme.outline,
        ),
        const SizedBox(height: 16),
        Text(
          tr('Import transactions from a CSV file'),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'In Google Sheets or Excel, save your sheet as CSV (in Sheets: File, '
            'Download, Comma-separated values). Then choose that file here. '
            'You will say which column is which, and see a preview before '
            'anything is added.',
          ),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 16),
          Text(
            error!,
            key: const ValueKey('import-error'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
