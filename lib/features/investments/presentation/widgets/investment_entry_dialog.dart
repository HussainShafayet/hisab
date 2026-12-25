import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/result_line.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/debts/presentation/widgets/day_field.dart';
import 'package:hishab/features/investments/data/investments_repository.dart';
import 'package:hishab/features/investments/domain/investment.dart';
import 'package:hishab/features/investments/presentation/providers/investments_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:intl/intl.dart';

/// Asks for one line of an investment and saves it. A share needs the
/// [shareable] profit lines it can come out of, at least one; money handed back
/// needs the [owners] it can go to, at least one. A share is filled with the
/// name of the only owner, if there is one. True when it was saved, null when
/// cancelled.
Future<bool?> showInvestmentEntryDialog(
  BuildContext context, {
  required InvestmentItem item,
  required InvestmentEntryKind kind,
  List<ShareableProfit> shareable = const [],
  List<OthersMoney> owners = const [],
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => _EntryDialog(
      item: item,
      kind: kind,
      shareable: shareable,
      owners: owners,
    ),
  );
}

class _EntryDialog extends ConsumerStatefulWidget {
  const _EntryDialog({
    required this.item,
    required this.kind,
    required this.shareable,
    required this.owners,
  });

  final InvestmentItem item;
  final InvestmentEntryKind kind;
  final List<ShareableProfit> shareable;
  final List<OthersMoney> owners;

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

  /// Who money is handed back to.
  OthersMoney? _owner;

  bool get _isShare => widget.kind == InvestmentEntryKind.profitShare;
  bool get _isOthersIn => widget.kind == InvestmentEntryKind.othersIn;
  bool get _isBack => widget.kind == InvestmentEntryKind.othersBack;

  @override
  void initState() {
    super.initState();
    if (_isShare) {
      _useSource(widget.shareable.first);
      if (widget.owners.length == 1) _note.text = widget.owners.single.person;
    }
    if (_isBack) {
      _useOwner(widget.owners.first);
      _accountId = ref.read(preferencesProvider).defaultAccountId;
    }
  }

  /// Starts at all of [owner]'s money.
  void _useOwner(OthersMoney owner) {
    _owner = owner;
    _note.text = owner.person;
    _amount.value = allSelected(poishaToInput(owner.held));
  }

  /// Starts the share at all that is left of [source], paid from the account
  /// the profit came into.
  void _useSource(ShareableProfit source) {
    _source = source;
    _amount.value = allSelected(poishaToInput(source.left));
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
    InvestmentEntryKind.othersIn => tr("Someone else's money"),
    InvestmentEntryKind.othersBack => tr('Gave their money back'),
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
    InvestmentEntryKind.othersIn => tr(
      'The part of the money in it that is someone else\'s. It is not counted '
      'as yours. Choose an account only if this money is not in your accounts '
      'yet.',
    ),
    InvestmentEntryKind.othersBack => tr(
      'Their money, handed back to them. It is not spending.',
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
          accountId: _isBack
              ? _chosenAccount(
                  ref.read(accountsProvider(false)).value ?? const [],
                )
              : _accountId,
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

  /// How much is in it after this, for the two that change it.
  String? get _result {
    final amount = parseTakaToPoisha(_amount.text);
    if (amount == null || amount <= 0) return null;
    final after = switch (widget.kind) {
      InvestmentEntryKind.putIn => widget.item.stillIn + amount,
      InvestmentEntryKind.takeBack => widget.item.stillIn - amount,
      _ => -1,
    };
    if (after < 0) return null;
    return tr('{amount} will be in it after this.', {
      'amount': formatPoisha(after),
    });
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
              if (_isBack && widget.owners.length > 1) ...[
                DropdownButtonFormField<String>(
                  key: const ValueKey('investment-owner'),
                  initialValue: _owner!.person,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: tr('Whose money')),
                  items: [
                    for (final owner in widget.owners)
                      DropdownMenuItem<String>(
                        value: owner.person,
                        child: Text(
                          '${owner.person} · ${formatPoisha(owner.held)}',
                        ),
                      ),
                  ],
                  onChanged: (person) => setState(
                    () => _useOwner(
                      widget.owners.firstWhere((o) => o.person == person),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_isBack && widget.owners.length == 1) ...[
                Text(
                  widget.owners.single.person,
                  key: const ValueKey('investment-owner-name'),
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
              ],
              if (_isOthersIn) ...[
                TextField(
                  key: const ValueKey('investment-person'),
                  controller: _note,
                  autofocus: true,
                  maxLength: InvestmentsRepository.maxNoteLength,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: tr('Whose money')),
                ),
                const SizedBox(height: 4),
              ],
              MoneyFormField(
                key: const ValueKey('investment-amount'),
                controller: _amount,
                label: tr('Amount'),
                autofocus: !_isOthersIn,
                onChanged: (_) => setState(() {}),
              ),
              ResultLine(_result),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                // A share starts on its profit's account, so the field is made
                // again for another profit and once the accounts have loaded.
                key: _isShare || _isBack
                    ? ValueKey(
                        'investment-account-${_source?.entry.id}'
                        '-${accounts.isNotEmpty}',
                      )
                    : const ValueKey('investment-account'),
                initialValue: _chosenAccount(accounts),
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr('Account (optional)'),
                  helperText:
                      widget.kind == InvestmentEntryKind.putIn ||
                          _isShare ||
                          _isBack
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
              // For others' money the note is their name, asked above.
              if (!_isOthersIn && !_isBack) ...[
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
              ],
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
  late final _value = filledIn(
    widget.item.investment.currentValue == null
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

  /// How the typed value compares with what it cost.
  String? get _result {
    final value = parseTakaToPoisha(_value.text);
    if (value == null || value < 0) return null;
    final more = value - widget.item.stillIn;
    if (more == 0) return tr('The same as it cost.');
    final values = {'amount': formatPoisha(more.abs())};
    return more > 0
        ? tr('{amount} more than it cost.', values)
        : tr('{amount} less than it cost.', values);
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
                onChanged: (_) => setState(() {}),
              ),
              ResultLine(_result),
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
