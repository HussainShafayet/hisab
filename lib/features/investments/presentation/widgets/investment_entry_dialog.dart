import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/debts/presentation/widgets/day_field.dart';
import 'package:hishab/features/investments/data/investments_repository.dart';
import 'package:hishab/features/investments/domain/investment.dart';
import 'package:hishab/features/investments/presentation/providers/investments_providers.dart';
import 'package:intl/intl.dart';

/// Asks for the money put in, the profit received, the money taken back or
/// the share of a profit paid to someone else, and saves it. A share needs the
/// [shareable] profit lines it can come out of, at least one. True when it was
/// saved, null when cancelled.
Future<bool?> showInvestmentEntryDialog(
  BuildContext context, {
  required InvestmentItem item,
  required InvestmentEntryKind kind,
  List<ShareableProfit> shareable = const [],
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) =>
        _EntryDialog(item: item, kind: kind, shareable: shareable),
  );
}

class _EntryDialog extends ConsumerStatefulWidget {
  const _EntryDialog({
    required this.item,
    required this.kind,
    required this.shareable,
  });

  final InvestmentItem item;
  final InvestmentEntryKind kind;
  final List<ShareableProfit> shareable;

  @override
  ConsumerState<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends ConsumerState<_EntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late DateTime _day = dateOnly(ref.read(clockProvider)());
  int? _accountId;
  bool _saving = false;
  String? _error;

  /// The profit a share comes out of.
  ShareableProfit? _source;

  bool get _isShare => widget.kind == InvestmentEntryKind.profitShare;

  @override
  void initState() {
    super.initState();
    if (_isShare) _useSource(widget.shareable.first);
  }

  /// Starts the share at all that is left of [source], paid from the account
  /// the profit came into.
  void _useSource(ShareableProfit source) {
    _source = source;
    _amount.text = poishaToInput(source.left);
    _accountId = source.entry.accountId;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  String get _title => switch (widget.kind) {
    InvestmentEntryKind.putIn => tr('Put money in'),
    InvestmentEntryKind.profit => tr('Got profit'),
    InvestmentEntryKind.takeBack => tr('Took money back'),
    InvestmentEntryKind.profitShare => tr('Paid a profit share'),
  };

  String get _hint => switch (widget.kind) {
    InvestmentEntryKind.putIn => tr(
      'Money you put into it. It is not counted as spending.',
    ),
    InvestmentEntryKind.profit => tr(
      'Profit you received. It counts as income.',
    ),
    InvestmentEntryKind.takeBack => tr(
      'Part of the money you put in, taken back. It is not income.',
    ),
    InvestmentEntryKind.profitShare => tr(
      'A part of the profit that is someone else\'s. It is not spending, and '
      'it no longer counts as your income.',
    ),
  };

  Future<void> _pickDay() async {
    final today = dateOnly(ref.read(clockProvider)());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked != null && mounted) setState(() => _day = dateOnly(picked));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = parseTakaToPoisha(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = tr('The amount must be above zero.'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repository = ref.read(investmentsRepositoryProvider);
      final date = combineDayWithTime(_day, ref.read(clockProvider)());
      if (_isShare) {
        await repository.shareProfit(
          _source!.entry.id,
          amount: amount,
          date: date,
          note: _note.text,
          accountId: _chosenAccount(
            ref.read(accountsProvider(false)).value ?? const [],
          ),
        );
      } else {
        await repository.addEntry(
          widget.item.investment.id,
          kind: widget.kind,
          amount: amount,
          date: date,
          note: _note.text,
          accountId: _accountId,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _error = describeError(e);
          _saving = false;
        });
      }
    }
  }

  /// The chosen account, unless it is not one that can be used (the profit's
  /// account may have been archived since).
  int? _chosenAccount(List<AccountWithBalance> accounts) =>
      accounts.any((a) => a.account.id == _accountId) ? _accountId : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounts =
        ref.watch(accountsProvider(false)).value ??
        const <AccountWithBalance>[];

    return AlertDialog(
      title: Text(_title),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _hint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              if (_isShare && widget.shareable.length > 1) ...[
                DropdownButtonFormField<int>(
                  key: const ValueKey('investment-share-source'),
                  initialValue: _source!.entry.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr('From which profit'),
                  ),
                  items: [
                    for (final source in widget.shareable)
                      DropdownMenuItem<int>(
                        value: source.entry.id,
                        child: Text(
                          '${DateFormat('d MMM yyyy').format(source.entry.date)}'
                          ' · ${formatPoisha(source.left)}',
                        ),
                      ),
                  ],
                  onChanged: (id) => setState(
                    () => _useSource(
                      widget.shareable.firstWhere((s) => s.entry.id == id),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              MoneyFormField(
                key: const ValueKey('investment-amount'),
                controller: _amount,
                label: tr('Amount'),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                // A share starts on its profit's account, so the field is made
                // again for another profit and once the accounts have loaded.
                key: _isShare
                    ? ValueKey(
                        'investment-account-${_source!.entry.id}'
                        '-${accounts.isNotEmpty}',
                      )
                    : const ValueKey('investment-account'),
                initialValue: _chosenAccount(accounts),
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr('Account (optional)'),
                  helperText:
                      widget.kind == InvestmentEntryKind.putIn || _isShare
                      ? tr('The money leaves this account.')
                      : tr('The money arrives in this account.'),
                  helperMaxLines: 2,
                ),
                items: [
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text(tr('Only record it')),
                  ),
                  for (final item in accounts)
                    DropdownMenuItem<int?>(
                      value: item.account.id,
                      child: Text(item.account.name),
                    ),
                ],
                onChanged: (value) => setState(() => _accountId = value),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('investment-note'),
                controller: _note,
                maxLength: InvestmentsRepository.maxNoteLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: _isShare
                      ? tr('To whom (optional)')
                      : tr('Note (optional)'),
                ),
              ),
              const SizedBox(height: 4),
              DayField(label: tr('Date'), value: _day, onPick: _pickDay),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  key: const ValueKey('investment-error'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          key: const ValueKey('investment-save'),
          onPressed: _saving ? null : _save,
          child: Text(tr('Save')),
        ),
      ],
    );
  }
}

/// Asks what the money still in the investment is worth now, and saves it.
/// True when it was saved, null when cancelled.
Future<bool?> showInvestmentValueDialog(
  BuildContext context, {
  required InvestmentItem item,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => _ValueDialog(item: item),
  );
}

class _ValueDialog extends ConsumerStatefulWidget {
  const _ValueDialog({required this.item});

  final InvestmentItem item;

  @override
  ConsumerState<_ValueDialog> createState() => _ValueDialogState();
}

class _ValueDialogState extends ConsumerState<_ValueDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _value = TextEditingController(
    text: widget.item.investment.currentValue == null
        ? ''
        : poishaToInput(widget.item.investment.currentValue!),
  );
  String? _error;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _save(int? value) async {
    try {
      await ref
          .read(investmentsRepositoryProvider)
          .setCurrentValue(widget.item.investment.id, value);
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(tr('What is it worth now?')),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  'What the money still in it would be worth if you took it '
                  'out today. Without a value, it counts as what it cost: '
                  '{amount}.',
                  {'amount': formatPoisha(widget.item.stillIn)},
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              MoneyFormField(
                key: const ValueKey('investment-value'),
                controller: _value,
                label: tr('Worth now'),
                autofocus: true,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  key: const ValueKey('investment-error'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        if (widget.item.investment.currentValue != null)
          TextButton(
            key: const ValueKey('investment-value-clear'),
            onPressed: () => _save(null),
            child: Text(tr('Back to cost')),
          ),
        FilledButton(
          key: const ValueKey('investment-value-save'),
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            _save(parseTakaToPoisha(_value.text));
          },
          child: Text(tr('Save')),
        ),
      ],
    );
  }
}
