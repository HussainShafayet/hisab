import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/backup/domain/csv_table.dart';
import 'package:hishab/features/backup/domain/import_mapping.dart';
import 'package:hishab/features/backup/domain/sheet_date.dart';
import 'package:intl/intl.dart';

/// The second step: say which column is which.
class ImportMapStep extends StatelessWidget {
  const ImportMapStep({
    required this.fileName,
    required this.table,
    required this.hasHeader,
    required this.mapping,
    required this.accounts,
    required this.onHasHeaderChanged,
    required this.onFieldChanged,
    required this.onDateFormatChanged,
    required this.onTypeSourceChanged,
    required this.onDefaultAccountChanged,
    required this.onCreateAccount,
    this.remembered = false,
    super.key,
  });

  final String fileName;
  final CsvTable table;
  final bool hasHeader;
  final ImportMapping mapping;

  /// The accounts that can be chosen as the default.
  final List<Account> accounts;

  final ValueChanged<bool> onHasHeaderChanged;
  final void Function(ImportField field, int? column) onFieldChanged;
  final ValueChanged<SheetDateFormat> onDateFormatChanged;
  final ValueChanged<TypeSource> onTypeSourceChanged;
  final ValueChanged<int?> onDefaultAccountChanged;
  final VoidCallback onCreateAccount;

  /// The columns were set the way they were for the last file like this.
  final bool remembered;

  /// The first non-empty cell of [column], to show what the column holds.
  String _sample(int column) {
    for (final row in table.rows) {
      if (row[column].isNotEmpty) {
        final text = row[column];
        return text.length > 24 ? '${text.substring(0, 24)}…' : text;
      }
    }
    return '';
  }

  String _dateExample() {
    final column = mapping.columnOf(ImportField.date);
    if (column == null) return '';
    final text = [
      for (final row in table.rows)
        if (row[column].isNotEmpty) row[column],
    ].firstOrNull;
    if (text == null) return tr('The date column is empty.');
    final date = parseSheetDate(text, mapping.dateFormat);
    return date == null
        ? tr('"{text}" cannot be read in this order.', {'text': text})
        : tr('"{text}" is {date}.', {
            'text': text,
            'date': DateFormat('d MMMM yyyy').format(date),
          });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasAccountColumn = mapping.columnOf(ImportField.account) != null;
    final hasTypeColumn = mapping.columnOf(ImportField.type) != null;

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Text(fileName, style: theme.textTheme.titleSmall),
                Text(
                  tr('{rows} rows, {columns} columns', {
                    'rows': table.rows.length,
                    'columns': table.columnCount,
                  }),
                  key: const ValueKey('file-summary'),
                  style: theme.textTheme.bodySmall,
                ),
                SwitchListTile(
                  key: const ValueKey('has-header'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('The first row has column names')),
                  value: hasHeader,
                  onChanged: onHasHeaderChanged,
                ),
              ],
            ),
          ),
        ),
        if (remembered)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              tr(
                'The columns are set as they were for your last file like '
                'this. Check them.',
              ),
              key: const ValueKey('remembered-mapping'),
              style: theme.textTheme.bodySmall,
            ),
          ),
        heading(tr('Which column is which?')),
        for (final field in ImportField.values.where(
          (f) => f.isAskedFor(mapping.typeSource),
        ))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<int?>(
              key: ValueKey('field-${field.name}-${mapping.columnOf(field)}'),
              initialValue: mapping.columnOf(field),
              isExpanded: true,
              decoration: InputDecoration(
                labelText: field.isRequired ? '${field.label} *' : field.label,
              ),
              items: [
                DropdownMenuItem<int?>(
                  value: null,
                  child: Text(
                    field.isRequired
                        ? tr('Choose a column')
                        : tr('Not in my file'),
                  ),
                ),
                for (var i = 0; i < table.columnCount; i++)
                  DropdownMenuItem<int?>(
                    value: i,
                    child: Text(
                      _sample(i).isEmpty
                          ? table.headers[i]
                          : '${table.headers[i]}  ·  ${_sample(i)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (column) => onFieldChanged(field, column),
            ),
          ),
        heading(tr('Dates')),
        DropdownButtonFormField<SheetDateFormat>(
          key: ValueKey('date-format-${mapping.dateFormat.name}'),
          initialValue: mapping.dateFormat,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr('Dates are written as'),
            helperText: _dateExample(),
          ),
          items: [
            for (final format in SheetDateFormat.values)
              DropdownMenuItem(
                value: format,
                child: Text('${format.label}  (${format.example})'),
              ),
          ],
          onChanged: (format) {
            if (format != null) onDateFormatChanged(format);
          },
        ),
        heading(tr('Income and expense')),
        DropdownButtonFormField<TypeSource>(
          key: ValueKey(
            'type-source-${mapping.typeSource.name}-$hasTypeColumn',
          ),
          initialValue: mapping.typeSource,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr('Income or expense comes from'),
          ),
          items: [
            for (final source in TypeSource.values)
              DropdownMenuItem(
                value: source,
                enabled: source != TypeSource.column || hasTypeColumn,
                child: Text(source.label),
              ),
          ],
          onChanged: (source) {
            if (source != null) onTypeSourceChanged(source);
          },
        ),
        heading(tr('Account')),
        DropdownButtonFormField<int?>(
          key: ValueKey(
            'default-account-${mapping.defaultAccountId}-$hasAccountColumn',
          ),
          initialValue: mapping.defaultAccountId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: hasAccountColumn
                ? tr('Account for rows that have none')
                : tr('Account for these transactions'),
            helperText: accounts.isEmpty
                ? tr(
                    'You have no accounts yet. Choose an Account column above '
                    'and the accounts in your file will be created.',
                  )
                : null,
            helperMaxLines: 3,
          ),
          items: [
            DropdownMenuItem<int?>(value: null, child: Text(tr('None'))),
            for (final account in accounts)
              DropdownMenuItem<int?>(
                value: account.id,
                child: Text(account.name),
              ),
          ],
          onChanged: onDefaultAccountChanged,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey('create-account'),
            onPressed: onCreateAccount,
            icon: const Icon(Icons.add),
            label: Text(tr('New account')),
          ),
        ),
      ],
    );
  }
}
