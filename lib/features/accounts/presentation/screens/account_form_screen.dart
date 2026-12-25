import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/card_flight.dart';
import 'package:hishab/core/widgets/discard_guard.dart';
import 'package:hishab/core/widgets/form_save_bar.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/domain/account_suggestions.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_card.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_type_ui.dart';
import 'package:hishab/features/reminders/reminder_sync.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:intl/intl.dart';

/// Creates an account, or edits the one with [accountId].
class AccountFormScreen extends ConsumerWidget {
  const AccountFormScreen({this.accountId, super.key});

  final int? accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = accountId;
    if (id == null) return const _AccountForm();

    final loaded = ref.watch(accountProvider(id));
    // The page opens with what the screen behind it knows, until its own data
    // is there, so the card can fly over.
    final known = loaded.isLoading && !loaded.hasValue
        ? ref
              .watch(accountsProvider(false))
              .value
              ?.where((a) => a.account.id == id)
              .firstOrNull
              ?.account
        : null;
    return (known == null ? loaded : AsyncData<Account?>(known)).when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(tr('Edit account'))),
        body: const LoadingView(),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: Text(tr('Edit account'))),
        body: ErrorView(
          message: '$error',
          onRetry: () => ref.invalidate(accountProvider(id)),
        ),
      ),
      data: (account) => account == null
          ? Scaffold(
              appBar: AppBar(title: Text(tr('Edit account'))),
              body: ErrorView(message: tr('This account no longer exists.')),
            )
          : _AccountForm(initial: account),
    );
  }
}

class _AccountForm extends ConsumerStatefulWidget {
  const _AccountForm({this.initial});

  final Account? initial;

  @override
  ConsumerState<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<_AccountForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  // For a credit card the field holds what is owed, so the opposite sign of
  // the opening balance.
  late final _openingBalance = TextEditingController(
    text: widget.initial == null || widget.initial!.openingBalance == 0
        ? ''
        : poishaToInput(
            widget.initial!.isCreditCard
                ? -widget.initial!.openingBalance
                : widget.initial!.openingBalance,
          ),
  );
  late final _creditLimit = TextEditingController(
    text: widget.initial?.creditLimit == null
        ? ''
        : poishaToInput(widget.initial!.creditLimit!),
  );
  late final _usdLimit = TextEditingController(
    text: widget.initial?.usdLimit == null
        ? ''
        : poishaToInput(widget.initial!.usdLimit!),
  );
  late int? _billDueDay = widget.initial?.billDueDay;
  late DollarReset? _usdReset = widget.initial?.dollarReset;
  late DateTime? _endorsedOn = widget.initial?.usdCycleStart;
  late final _usdUsedBefore = TextEditingController(
    text: widget.initial?.usdUsedBefore == null
        ? ''
        : poishaToInput(widget.initial!.usdUsedBefore!),
  );
  late AccountType _type = widget.initial?.type ?? AccountType.cash;
  late bool _includeInTotal = widget.initial?.includeInTotal ?? true;
  final _nameFocus = FocusNode();
  final _balanceFocus = FocusNode();
  final _scroll = ScrollController();
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  @override
  void dispose() {
    _name.dispose();
    _openingBalance.dispose();
    _creditLimit.dispose();
    _usdLimit.dispose();
    _usdUsedBefore.dispose();
    _nameFocus.dispose();
    _balanceFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _isCard => _type == AccountType.creditCard;

  bool get _isDebit => _type == AccountType.card;

  /// A card, debit or credit: the kinds that can have a dollar limit.
  bool get _isAnyCard => _isCard || _isDebit;

  /// How the dollar limit starts again, as the form stands. A credit card
  /// starts again when its bill is paid, as a dollar limit did before; a debit
  /// card every year.
  DollarReset get _reset {
    final chosen = _usdReset;
    if (chosen == null || (chosen == DollarReset.bill && !_isCard)) {
      return _isCard ? DollarReset.bill : DollarReset.yearly;
    }
    return chosen;
  }

  /// The dollar limit typed, in cents, when it is a number above zero.
  int? get _usdLimitCents {
    if (!_isAnyCard) return null;
    final typed = parseTakaToPoisha(_usdLimit.text);
    return typed == null || typed <= 0 ? null : typed;
  }

  Future<void> _pickEndorsedOn() async {
    final today = dateOnly(ref.read(clockProvider)());
    final picked = await showDatePicker(
      context: context,
      initialDate: _endorsedOn ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: tr('The day the card was endorsed'),
    );
    if (picked != null) setState(() => _endorsedOn = picked);
  }

  /// The opening balance in poisha. A credit card's field holds what is owed,
  /// which is a balance below zero.
  int get _openingPoisha {
    final typed = parseTakaToPoisha(_openingBalance.text) ?? 0;
    return _isCard ? -typed : typed;
  }

  void _setType(AccountType type) {
    // The sign of the field flips between a credit card and anything else, so
    // what was typed keeps meaning the same money.
    if ((type == AccountType.creditCard) != _isCard) {
      final typed = parseTakaToPoisha(_openingBalance.text);
      if (typed != null && typed != 0) {
        _openingBalance.text = poishaToInput(-typed);
      }
    }
    setState(() => _type = type);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final repository = ref.read(accountsRepositoryProvider);
    final openingBalance = _openingPoisha;
    final limit = _isCard ? parseTakaToPoisha(_creditLimit.text) : null;
    final usdLimit = _isAnyCard ? parseTakaToPoisha(_usdLimit.text) : null;
    final dueDay = _isCard ? _billDueDay : null;
    final reset = usdLimit == null ? null : _reset;
    final endorsedOn = reset != null && reset.hasPeriod
        ? (_endorsedOn ?? dateOnly(ref.read(clockProvider)()))
        : null;
    final usedBefore = reset == null || reset == DollarReset.bill
        ? null
        : parseTakaToPoisha(_usdUsedBefore.text);
    try {
      if (_isEditing) {
        await repository.updateAccount(
          widget.initial!.id,
          name: _name.text,
          type: _type,
          openingBalance: openingBalance,
          includeInTotal: _includeInTotal,
          creditLimit: limit,
          usdLimit: usdLimit,
          usdReset: reset,
          usdCycleStart: endorsedOn,
          usdUsedBefore: usedBefore,
          billDueDay: dueDay,
        );
      } else {
        await repository.createAccount(
          name: _name.text,
          type: _type,
          openingBalance: openingBalance,
          includeInTotal: _includeInTotal,
          creditLimit: limit,
          usdLimit: usdLimit,
          usdReset: reset,
          usdCycleStart: endorsedOn,
          usdUsedBefore: usedBefore,
          billDueDay: dueDay,
        );
      }
      // Bill days set the reminders.
      ref.invalidate(reminderSyncProvider);
      if (mounted) context.pop();
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _error = describeError(e);
          _saving = false;
        });
      }
    }
  }

  /// The account as it will look, for the card at the top.
  Account get _preview => Account(
    id: widget.initial?.id ?? 0,
    name: _name.text.trim().isEmpty ? tr('Account name') : _name.text.trim(),
    type: _type,
    openingBalance: _openingPoisha,
    includeInTotal: _includeInTotal,
    isArchived: false,
    creditLimit: _isCard ? parseTakaToPoisha(_creditLimit.text) : null,
    usdLimit: _usdLimitCents,
    usdReset: _usdLimitCents == null ? null : _reset,
    usdCycleStart: _endorsedOn,
    usdUsedBefore: parseTakaToPoisha(_usdUsedBefore.text),
    billDueDay: _isCard ? _billDueDay : null,
  );

  /// How the dollars start again, the day it was endorsed and what was used
  /// before: under the dollar limit once there is one.
  List<Widget> _allowanceFields(ThemeData theme) {
    final reset = _reset;
    final endorsed = _endorsedOn ?? dateOnly(ref.read(clockProvider)());
    final day = endorsed.day;
    final onDay = reset == DollarReset.yearly
        ? tr('Starts again every year on {date}.', {
            'date': DateFormat('d MMMM').format(endorsed),
          })
        : tr('Starts again on day {day} of every month.', {'day': day});
    return [
      const SizedBox(height: 16),
      DropdownButtonFormField<DollarReset>(
        key: const ValueKey('usd-reset'),
        initialValue: reset,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: tr('Starts again'),
          helperText: switch (reset) {
            DollarReset.bill => tr(
              'Paying the bill brings the dollar limit back.',
            ),
            DollarReset.never => tr(
              'One total: it only goes down as you spend.',
            ),
            DollarReset.monthly => tr(
              'Every month from the day it was endorsed.',
            ),
            DollarReset.yearly => tr(
              'Every year from the day it was endorsed.',
            ),
          },
          helperMaxLines: 2,
        ),
        items: [
          for (final option in DollarReset.values)
            if (option != DollarReset.bill || _isCard)
              DropdownMenuItem(value: option, child: Text(_resetLabel(option))),
        ],
        onChanged: (value) => setState(() => _usdReset = value),
      ),
      if (reset.hasPeriod) ...[
        const SizedBox(height: 8),
        ListTile(
          key: const ValueKey('usd-endorsed-on'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(tr('Endorsed on')),
          subtitle: Text(
            '${localizeDigits(DateFormat('d MMM yyyy').format(endorsed))}\n'
            '$onDay',
          ),
          isThreeLine: true,
          onTap: _pickEndorsedOn,
        ),
      ],
      if (reset != DollarReset.bill) ...[
        const SizedBox(height: 8),
        MoneyFormField(
          key: const ValueKey('usd-used-before'),
          controller: _usdUsedBefore,
          label: reset == DollarReset.never
              ? tr('Already used (optional)')
              : tr('Already used in this period (optional)'),
          prefix: '\$ ',
          isRequired: false,
          onChanged: (_) => setState(() {}),
          helperText: tr(
            'Dollars spent before you added the card here, so it matches '
            'your bank.',
          ),
        ),
      ],
    ];
  }

  String _resetLabel(DollarReset reset) => switch (reset) {
    DollarReset.bill => tr('When the bill is paid'),
    DollarReset.never => tr('Never'),
    DollarReset.monthly => tr('Every month'),
    DollarReset.yearly => tr('Every year'),
  };

  void _useSuggestion(String name) {
    setState(() {
      _name.value = TextEditingValue(
        text: name,
        selection: TextSelection.collapsed(offset: name.length),
      );
    });
  }

  /// What is still missing.
  FormStep? get _next => _name.text.trim().isEmpty
      ? FormStep(
          tr('Write the name'),
          () => goToField(_nameFocus, top: _scroll),
          quiet: true,
        )
      : null;

  /// What a new account starts with, in one sentence.
  String? _sentence() {
    if (_isEditing) return null;
    final opening = _openingPoisha;
    final values = {
      'name': _name.text.trim(),
      'amount': formatPoisha(opening.abs()),
    };
    if (_isCard && opening == 0) {
      return tr('{name} starts with nothing owed.', values);
    }
    return opening < 0
        ? tr('{name} starts with {amount} owed.', values)
        : tr('{name} starts with {amount}.', values);
  }

  /// What the text fields held on opening, to tell if anything was typed.
  late final _snapshot = TextSnapshot([
    _name,
    _openingBalance,
    _creditLimit,
    _usdLimit,
    _usdUsedBefore,
  ]);

  @override
  Widget build(BuildContext context) =>
      DiscardGuard(snapshot: _snapshot, child: _buildForm(context));

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    // A credit card is a Standard feature: not offered in Simple, unless this
    // account already is one.
    final cards = ref.watch(featureOnProvider(AppFeature.creditCards));
    final dollarsOn = ref.watch(featureOnProvider(AppFeature.dollars));
    final types = [
      for (final type in AccountType.values)
        if (type != AccountType.creditCard || cards || _type == type) type,
    ];
    final typedName = _name.text.trim().toLowerCase();
    final suggestions = [
      for (final name in accountNameSuggestions(_type))
        if (name.toLowerCase() != typedName) name,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? tr('Edit account') : tr('New account')),
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  // How the account will look. Editing shows no balance: the
                  // opening balance is only part of it.
                  CardFlight(
                    tag: 'account-${widget.initial?.id}',
                    child: AccountCard(
                      key: const ValueKey('account-preview'),
                      account: _preview,
                      balance: _isEditing ? null : _preview.openingBalance,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    tr('Kind of account'),
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < types.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          for (final type in types.skip(i).take(2))
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: type == types[i] ? 6 : 0,
                                  left: type == types[i] ? 0 : 6,
                                ),
                                child: _TypeTile(
                                  type: type,
                                  selected: _type == type,
                                  onTap: () => _setType(type),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _name,
                    focusNode: _nameFocus,
                    onEditingComplete: _balanceFocus.requestFocus,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        AccountsRepository.maxNameLength,
                      ),
                    ],
                    decoration: InputDecoration(labelText: tr('Name')),
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? tr('Enter a name')
                        : null,
                  ),
                  if (!_isEditing && suggestions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 0,
                      children: [
                        for (final name in suggestions)
                          ActionChip(
                            key: ValueKey('suggestion-$name'),
                            label: Text(name),
                            onPressed: () => _useSuggestion(name),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  MoneyFormField(
                    controller: _openingBalance,
                    focusNode: _balanceFocus,
                    label: _isCard
                        ? tr('Already owed on this card')
                        : tr('Opening balance'),
                    allowNegative: true,
                    isRequired: false,
                    onChanged: (_) => setState(() {}),
                    helperText: _isCard
                        ? tr(
                            'What you owe the bank right now. '
                            'Leave empty for 0.',
                          )
                        : tr(
                            'What the account held when you started. '
                            'Leave empty for 0.',
                          ),
                  ),
                  if (_isCard) ...[
                    const SizedBox(height: 16),
                    Container(
                      key: const ValueKey('card-guide'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: Corners.small,
                      ),
                      child: Text(
                        tr(
                          'To spend on this card, add an expense with it. For '
                          'a purchase in dollars, fill in the dollar box too. '
                          'When the bill comes, tap Pay bill under the card.',
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(height: 16),
                    MoneyFormField(
                      key: const ValueKey('credit-limit'),
                      controller: _creditLimit,
                      label: tr('Credit limit (optional)'),
                      isRequired: false,
                      onChanged: (_) => setState(() {}),
                      helperText: tr(
                        'The most this card can owe. It shows how much you '
                        'can still spend.',
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int?>(
                      key: const ValueKey('bill-due-day'),
                      initialValue: _billDueDay,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: tr('Bill due day (optional)'),
                        helperText: tr(
                          'The day of the month the bill is due. You get a '
                          'reminder the day before and on the day.',
                        ),
                        helperMaxLines: 3,
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(tr('Not set')),
                        ),
                        for (var day = 1; day <= 31; day++)
                          DropdownMenuItem<int?>(
                            value: day,
                            child: Text(
                              tr('Day {day} of every month', {'day': day}),
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _billDueDay = value),
                    ),
                  ],
                  if (_isAnyCard &&
                      (_isCard ||
                          dollarsOn ||
                          widget.initial?.usdLimit != null)) ...[
                    const SizedBox(height: 16),
                    MoneyFormField(
                      key: const ValueKey('usd-limit'),
                      controller: _usdLimit,
                      label: _isCard
                          ? tr('Limit in dollars (optional)')
                          : tr('Dollar allowance (optional)'),
                      prefix: '\$ ',
                      isRequired: false,
                      onChanged: (_) => setState(() {}),
                      helperText: _isCard
                          ? tr(
                              'For a dual currency card: the dollar limit '
                              'your bank shows, like 74. Then the limit above '
                              'is the taka limit only, like 111200.',
                            )
                          : tr(
                              'The dollars your bank endorsed this card for, '
                              'like 300. Every dollar you spend uses it up.',
                            ),
                    ),
                    if (_usdLimitCents != null) ..._allowanceFields(theme),
                  ],
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr('Include in total balance')),
                    subtitle: Text(
                      tr(
                        'Turn off for money you do not want counted, like '
                        'savings.',
                      ),
                    ),
                    value: _includeInTotal,
                    onChanged: (value) =>
                        setState(() => _includeInTotal = value),
                  ),
                ],
              ),
            ),
          ),
          FormSaveBar(
            next: _next,
            sentence: _sentence(),
            error: _error,
            saving: _saving,
            saveLabel: _isEditing ? tr('Save changes') : tr('Add account'),
            onSave: _save,
          ),
        ],
      ),
    );
  }
}

/// One kind of account to choose from: its color and icon, and a check when
/// chosen.
class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final AccountType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: type.label,
      child: InkWell(
        key: ValueKey('type-${type.name}'),
        onTap: onTap,
        borderRadius: Corners.card,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: Corners.card,
            color: selected ? scheme.primaryContainer : null,
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              GlossBadge(
                color: type.color,
                radius: 18,
                child: Icon(type.icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  type.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: selected ? FontWeight.w600 : null),
                ),
              ),
              if (selected) Icon(Icons.check_circle, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
