import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/backup/domain/import_plan.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:intl/intl.dart';

/// A category of the file that the person matched with one of the app's.
class MatchedCategory {
  const MatchedCategory({
    required this.key,
    required this.fileLabel,
    required this.appLabel,
  });

  /// The key the plan matches the file's rows by (`categoryKey`).
  final String key;

  /// The category as the file names it.
  final String fileLabel;

  /// The category of the app it was matched with, with what it is inside.
  final String appLabel;
}

enum _RowFilter { all, toImport, duplicates, errors, check }

/// The third step: what the import will do.
class ImportPreviewStep extends StatefulWidget {
  const ImportPreviewStep({
    required this.plan,
    this.matches = const [],
    this.onChooseCategory,
    this.onUseSuggestion,
    this.onClearMatch,
    super.key,
  });

  final ImportPlan plan;

  /// The categories matched with the app's by hand, so that they can be taken
  /// back.
  final List<MatchedCategory> matches;

  /// Asks which category of the app a new category should be.
  final ValueChanged<CategoryToCreate>? onChooseCategory;

  /// Matches a new category with the one that looks like it.
  final ValueChanged<CategoryToCreate>? onUseSuggestion;

  /// Takes a match back, by its key.
  final ValueChanged<String>? onClearMatch;

  /// The most rows listed, so the screen stays fast for a big file.
  static const maxRowsShown = 200;

  @override
  State<ImportPreviewStep> createState() => _ImportPreviewStepState();
}

class _ImportPreviewStepState extends State<ImportPreviewStep> {
  _RowFilter _filter = _RowFilter.all;

  List<PlannedRow> get _rows => switch (_filter) {
    _RowFilter.all => widget.plan.rows,
    _RowFilter.toImport =>
      widget.plan.rows.where((r) => r.status == RowStatus.ok).toList(),
    _RowFilter.duplicates =>
      widget.plan.rows.where((r) => r.status == RowStatus.duplicate).toList(),
    _RowFilter.errors =>
      widget.plan.rows.where((r) => r.status == RowStatus.error).toList(),
    _RowFilter.check =>
      widget.plan.rows.where((r) => r.warning != null).toList(),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final plan = widget.plan;
    final rows = _rows;
    final shown = rows.take(ImportPreviewStep.maxRowsShown).toList();

    Widget count(String key, int value, String label, Color? color) => Expanded(
      child: Column(
        children: [
          Text(
            localizeDigits('$value'),
            key: ValueKey(key),
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                count(
                  'count-import',
                  plan.importCount,
                  tr('will be\nimported'),
                  colors.income,
                ),
                count(
                  'count-duplicates',
                  plan.duplicateCount,
                  tr('already in\nthe app'),
                  null,
                ),
                count(
                  'count-errors',
                  plan.errorCount,
                  tr('cannot be\nread'),
                  plan.errorCount > 0 ? colors.expense : null,
                ),
              ],
            ),
          ),
        ),
        if (plan.warningCount > 0)
          Card(
            key: const ValueKey('odd-dates'),
            margin: const EdgeInsets.only(top: 8),
            child: ListTile(
              leading: Icon(
                Icons.warning_amber_rounded,
                color: theme.colorScheme.tertiary,
              ),
              title: Text(
                tr('{rows} to check', {
                  'rows': plural(plan.warningCount, '1 row', '{n} rows'),
                }),
              ),
              subtitle: Text(
                tr(
                  'Their dates do not fit the rows around them. They will be '
                  'imported as they are.',
                ),
              ),
              onTap: () => setState(() => _filter = _RowFilter.check),
            ),
          ),
        if (plan.accountChanges.isNotEmpty)
          Card(
            key: const ValueKey('balance-changes'),
            margin: const EdgeInsets.only(top: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('What changes in your accounts'),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  for (final change in plan.accountChanges)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(change.name),
                                if (change.isNew || !change.includeInTotal)
                                  Text(
                                    [
                                      if (change.isNew) tr('new account'),
                                      if (!change.includeInTotal)
                                        tr('not in your total balance'),
                                    ].join(' · '),
                                    style: theme.textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            '${change.change > 0 ? '+' : ''}'
                            '${formatPoisha(change.change)}',
                            key: ValueKey('balance-change-${change.name}'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: change.change < 0
                                  ? colors.expense
                                  : colors.income,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (plan.newAccounts.isNotEmpty || plan.newCategories.isNotEmpty)
          Card(
            key: const ValueKey('will-create'),
            margin: const EdgeInsets.only(top: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Will also be created'),
                    style: theme.textTheme.titleSmall,
                  ),
                  if (plan.newAccounts.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      tr('Accounts: {names}', {
                        'names': plan.newAccounts.join(', '),
                      }),
                    ),
                  ],
                  if (plan.newCategories.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(tr('Categories:')),
                    for (final category in plan.newCategories)
                      _NewCategoryRow(
                        category: category,
                        onChoose: widget.onChooseCategory,
                        onUseSuggestion: widget.onUseSuggestion,
                      ),
                  ],
                ],
              ),
            ),
          ),
        if (widget.matches.isNotEmpty)
          Card(
            key: const ValueKey('matched-categories'),
            margin: const EdgeInsets.only(top: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Matched with your categories'),
                    style: theme.textTheme.titleSmall,
                  ),
                  for (final match in widget.matches)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${match.fileLabel}  →  ${match.appLabel}',
                          ),
                        ),
                        IconButton(
                          key: ValueKey('unmatch-${match.key}'),
                          tooltip: tr('Take back'),
                          icon: const Icon(Icons.close),
                          onPressed: () => widget.onClearMatch?.call(match.key),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final (filter, label) in [
              (_RowFilter.all, tr('All')),
              (_RowFilter.toImport, tr('To import')),
              (_RowFilter.duplicates, tr('Already in the app')),
              (_RowFilter.errors, tr('Cannot be read')),
              if (plan.warningCount > 0) (_RowFilter.check, tr('To check')),
            ])
              ChoiceChip(
                label: Text(label),
                selected: _filter == filter,
                onSelected: (_) => setState(() => _filter = filter),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                tr('No rows here.'),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        for (final row in shown) _PlannedRowTile(row: row),
        if (rows.length > shown.length)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              tr('Showing the first {shown} of {total} rows.', {
                'shown': shown.length,
                'total': rows.length,
              }),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

/// A category the import will make, with a way to use one of the app's instead.
class _NewCategoryRow extends StatelessWidget {
  const _NewCategoryRow({
    required this.category,
    required this.onChoose,
    required this.onUseSuggestion,
  });

  final CategoryToCreate category;
  final ValueChanged<CategoryToCreate>? onChoose;
  final ValueChanged<CategoryToCreate>? onUseSuggestion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suggestion = category.suggestion;
    return Row(
      key: ValueKey('new-category-${category.key}'),
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('• ${category.label}'),
              if (suggestion != null)
                Text(
                  tr('Looks like "{name}", which you have.', {
                    'name': categoryLabel(suggestion.name),
                  }),
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
        if (suggestion != null)
          TextButton(
            key: ValueKey('use-suggestion-${category.key}'),
            onPressed: () => onUseSuggestion?.call(category),
            child: Text(tr('Use it')),
          ),
        IconButton(
          key: ValueKey('choose-category-${category.key}'),
          tooltip: tr('Use a category I have'),
          icon: const Icon(Icons.swap_horiz),
          onPressed: () => onChoose?.call(category),
        ),
      ],
    );
  }
}

class _PlannedRowTile extends StatelessWidget {
  const _PlannedRowTile({required this.row});

  final PlannedRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final parsed = row.parsed;

    final (icon, color) = switch (row.status) {
      RowStatus.ok when row.warning != null => (
        Icons.warning_amber_rounded,
        theme.colorScheme.tertiary,
      ),
      RowStatus.ok => (Icons.check_circle_outline, colors.income),
      RowStatus.duplicate => (
        Icons.content_copy_outlined,
        theme.colorScheme.outline,
      ),
      RowStatus.error => (Icons.error_outline, colors.expense),
    };

    final String title;
    final String subtitle;
    if (parsed == null) {
      title = tr('Row {number}', {'number': row.rowNumber});
      subtitle = row.error ?? '';
    } else {
      final typeLabel = switch (parsed.type) {
        TransactionType.income => tr('Income'),
        TransactionType.expense => tr('Expense'),
        TransactionType.transfer => tr('Transfer'),
      };
      title = '$typeLabel ${formatPoisha(parsed.amount)}';
      final where = parsed.type == TransactionType.transfer
          ? '${parsed.accountName} → ${parsed.toAccountName}'
          : '${parsed.accountName} · ${parsed.categoryPath.join(' > ')}';
      subtitle = [
        DateFormat('d MMM yyyy').format(parsed.date),
        where,
        if (parsed.note.isNotEmpty) parsed.note,
        if (row.status == RowStatus.duplicate)
          tr('Already in the app, skipped'),
        if (row.warning != null) row.warning!,
      ].join(' · ');
    }

    return ListTile(
      key: ValueKey('plan-row-${row.rowNumber}'),
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(icon, color: color),
      title: Text(title),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }
}
