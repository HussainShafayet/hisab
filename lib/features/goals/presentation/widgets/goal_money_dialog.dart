import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/result_line.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/debts/presentation/widgets/day_field.dart';
import 'package:hishab/features/goals/data/goals_repository.dart';
import 'package:hishab/features/goals/domain/goal.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// What was entered in the dialog. [amount] is always above zero: the caller
/// makes it negative for money taken out. [accountId] is the account the
/// money comes from (putting in) or goes to (taking out), and [placeId] the
/// account the goal's money is kept in; both null when it is only recorded.
typedef GoalMoney = ({
  int amount,
  DateTime date,
  String note,
  int? accountId,
  int? placeId,
});

/// Asks how much to put into [goal] ([putIn]) or take out of it, on which
/// day, with an optional note, and whether the money moves between accounts.
/// [saved] is what the goal holds now, and [held] how much of the goal is in each account it was moved to. Null
/// when cancelled.
Future<GoalMoney?> showGoalMoneyDialog(
  BuildContext context, {
  required bool putIn,
  required DateTime today,
  required SavingsGoal goal,
  required int saved,
  Map<int, int> held = const {},
}) {
  return showDialog<GoalMoney>(
    context: context,
    builder: (context) => _GoalMoneyDialog(
      putIn: putIn,
      today: today,
      goal: goal,
      saved: saved,
      held: held,
    ),
  );
}

class _GoalMoneyDialog extends ConsumerStatefulWidget {
  const _GoalMoneyDialog({
    required this.putIn,
    required this.today,
    required this.goal,
    required this.saved,
    required this.held,
  });

  final bool putIn;
  final DateTime today;
  final SavingsGoal goal;
  final int saved;
  final Map<int, int> held;

  @override
  ConsumerState<_GoalMoneyDialog> createState() => _GoalMoneyDialogState();
}

class _GoalMoneyDialogState extends ConsumerState<_GoalMoneyDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late DateTime _day = dateOnly(widget.today);

  /// Where the money comes from (putting in) or goes to (taking out).
  int? _accountId;

  /// The account the goal's money is kept in.
  int? _placeId;

  bool _started = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  /// The first choices, once the accounts are known. A goal whose money was
  /// moved before moves again from the default account; one that was only
  /// recorded stays that way.
  void _start(List<Account> accounts) {
    if (_started || accounts.isEmpty) return;
    _started = true;
    final ids = {for (final a in accounts) a.id};
    final preferred = ref.read(preferencesProvider).defaultAccountId;
    if (widget.putIn) {
      final usual = widget.goal.accountId;
      if (usual == null || !ids.contains(usual)) return;
      _placeId = usual;
      _accountId = _otherThan(accounts, usual, preferred);
    } else {
      if (widget.held.isEmpty) return;
      final most = widget.held.entries.reduce(
        (a, b) => b.value > a.value ? b : a,
      );
      if (!ids.contains(most.key)) return;
      _placeId = most.key;
      _accountId = _otherThan(accounts, most.key, preferred);
    }
  }

  /// [preferred] when it is there and is not [not], else the first other.
  int? _otherThan(List<Account> accounts, int not, int? preferred) {
    if (preferred != null &&
        preferred != not &&
        accounts.any((a) => a.id == preferred)) {
      return preferred;
    }
    for (final a in accounts) {
      if (a.id != not) return a.id;
    }
    return null;
  }

  Future<void> _pickDay() async {
    final today = dateOnly(widget.today);
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked != null && mounted) setState(() => _day = dateOnly(picked));
  }

  /// What the goal holds after this. Nothing when more is taken than it has:
  /// saving says so.
  String? get _result {
    final amount = parseTakaToPoisha(_amount.text);
    if (amount == null || amount <= 0) return null;
    final after = widget.saved + (widget.putIn ? amount : -amount);
    if (after < 0) return null;
    if (after >= widget.goal.target) return tr('Goal reached');
    return tr('{saved} of {target} after this.', {
      'saved': formatPoisha(after),
      'target': formatPoisha(widget.goal.target),
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final amount = parseTakaToPoisha(_amount.text);
    if (amount == null || amount <= 0) return;
    final moves = widget.putIn ? _accountId != null : _placeId != null;
    Navigator.of(context).pop((
      amount: amount,
      date: _day,
      note: _note.text.trim(),
      accountId: moves ? _accountId : null,
      placeId: moves ? _placeId : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final accounts = [
      for (final item
          in ref.watch(accountsProvider(false)).value ??
              const <AccountWithBalance>[])
        if (item.account.type != AccountType.creditCard) item.account,
    ];
    _start(accounts);
    final byId = {for (final a in accounts) a.id: a};

    return AlertDialog(
      title: Text(widget.putIn ? tr('Put money in') : tr('Take money out')),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MoneyFormField(
                key: const ValueKey('goal-money-amount'),
                controller: _amount,
                label: tr('Amount'),
                autofocus: true,
                onChanged: (_) => setState(() {}),
              ),
              ResultLine(_result),
              const SizedBox(height: 12),
              if (accounts.length >= 2) ...[
                if (widget.putIn)
                  ..._putInFields(accounts)
                else
                  ..._takeOutFields(accounts, byId),
                const SizedBox(height: 12),
              ],
              TextField(
                key: const ValueKey('goal-money-note'),
                controller: _note,
                maxLength: GoalsRepository.maxNoteLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: tr('Note (optional)')),
              ),
              const SizedBox(height: 4),
              DayField(label: tr('Date'), value: _day, onPick: _pickDay),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          key: const ValueKey('goal-money-save'),
          onPressed: _submit,
          child: Text(tr('Save')),
        ),
      ],
    );
  }

  /// From an account (or only recorded), and the account it is kept in.
  List<Widget> _putInFields(List<Account> accounts) => [
    DropdownButtonFormField<int?>(
      key: ValueKey('goal-money-from-${_started && _accountId != null}'),
      initialValue: _accountId,
      isExpanded: true,
      decoration: InputDecoration(labelText: tr('From')),
      items: [
        DropdownMenuItem<int?>(value: null, child: Text(tr('Only record it'))),
        for (final a in accounts)
          DropdownMenuItem<int?>(value: a.id, child: Text(a.name)),
      ],
      onChanged: (value) => setState(() {
        _accountId = value;
        if (value != null && (_placeId == null || _placeId == value)) {
          _placeId = _otherThan(accounts, value, widget.goal.accountId);
        }
      }),
    ),
    if (_accountId != null) ...[
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        key: ValueKey('goal-money-place-$_accountId'),
        initialValue: _placeId,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: tr('Keep it in'),
          helperText: tr('Moved as a transfer: not spending.'),
        ),
        items: [
          for (final a in accounts)
            if (a.id != _accountId)
              DropdownMenuItem<int>(value: a.id, child: Text(a.name)),
        ],
        validator: (value) =>
            value == null ? tr('Choose where the money is kept.') : null,
        onChanged: (value) => setState(() => _placeId = value),
      ),
    ],
  ];

  /// The account it is taken from (or only recorded), and where it goes.
  List<Widget> _takeOutFields(List<Account> accounts, Map<int, Account> byId) {
    final places = [
      for (final MapEntry(key: id, value: amount) in widget.held.entries)
        if (byId[id] case final account?) (account: account, amount: amount),
    ];
    return [
      DropdownButtonFormField<int?>(
        key: ValueKey('goal-money-from-${_started && _placeId != null}'),
        initialValue: _placeId,
        isExpanded: true,
        decoration: InputDecoration(labelText: tr('Take it from')),
        items: [
          DropdownMenuItem<int?>(
            value: null,
            child: Text(tr('Only record it')),
          ),
          for (final p in places)
            DropdownMenuItem<int?>(
              value: p.account.id,
              child: Text(
                tr('{account} (has {amount})', {
                  'account': p.account.name,
                  'amount': formatPoisha(p.amount),
                }),
              ),
            ),
        ],
        onChanged: (value) => setState(() {
          _placeId = value;
          if (value != null && (_accountId == null || _accountId == value)) {
            _accountId = _otherThan(
              accounts,
              value,
              ref.read(preferencesProvider).defaultAccountId,
            );
          }
        }),
      ),
      if (_placeId != null) ...[
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          key: ValueKey('goal-money-to-$_placeId'),
          initialValue: _accountId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr('Put it in'),
            helperText: tr('Moved as a transfer: not spending.'),
          ),
          items: [
            for (final a in accounts)
              if (a.id != _placeId)
                DropdownMenuItem<int>(value: a.id, child: Text(a.name)),
          ],
          validator: (value) => value == null ? tr('Choose an account.') : null,
          onChanged: (value) => setState(() => _accountId = value),
        ),
      ],
    ];
  }
}
