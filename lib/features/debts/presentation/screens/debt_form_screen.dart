import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/notifications/reminder_scheduler.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/discard_guard.dart';
import 'package:hishab/core/widgets/form_save_bar.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/categories/presentation/widgets/category_picker_sheet.dart';
import 'package:hishab/features/debts/data/debts_repository.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/presentation/providers/debts_providers.dart';
import 'package:hishab/features/debts/presentation/widgets/day_field.dart';
import 'package:hishab/features/debts/presentation/widgets/loan_account_field.dart';
import 'package:hishab/features/debts/presentation/widgets/loan_scene.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// Adds a loan, or edits the one with [debtId]. [initialPerson] fills in the
/// name of a new loan, and [initialDirection] says which way it starts (the tab
/// of the list the add button was on).
class DebtFormScreen extends ConsumerWidget {
  const DebtFormScreen({
    this.debtId,
    this.initialPerson,
    this.initialDirection,
    super.key,
  });

  final int? debtId;
  final String? initialPerson;
  final DebtDirection? initialDirection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = debtId;
    if (id == null) {
      return _DebtForm(
        initialPerson: initialPerson,
        initialDirection: initialDirection,
      );
    }
    return ref
        .watch(debtProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(tr('Edit loan'))),
            body: const LoadingView(),
          ),
          error: (error, _) => Scaffold(
            appBar: AppBar(title: Text(tr('Edit loan'))),
            body: ErrorView(message: describeError(error)),
          ),
          data: (item) => item == null
              ? Scaffold(
                  appBar: AppBar(title: Text(tr('Edit loan'))),
                  body: ErrorView(message: tr('This loan no longer exists.')),
                )
              : _DebtForm(initial: item.debt, paid: item.paid),
        );
  }
}

class _DebtForm extends ConsumerStatefulWidget {
  const _DebtForm({
    this.initial,
    this.paid = 0,
    this.initialPerson,
    this.initialDirection,
  });

  final Debt? initial;

  /// How much of the loan is paid already (editing only).
  final int paid;
  final String? initialPerson;
  final DebtDirection? initialDirection;

  @override
  ConsumerState<_DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends ConsumerState<_DebtForm> {
  final _formKey = GlobalKey<FormState>();
  late final _person = TextEditingController(
    text: widget.initial?.person ?? widget.initialPerson,
  );
  late final _amount = TextEditingController(
    text: widget.initial == null ? '' : poishaToInput(widget.initial!.amount),
  );
  late final _note = TextEditingController(text: widget.initial?.note);
  late DebtDirection _direction =
      widget.initial?.direction ??
      widget.initialDirection ??
      DebtDirection.lent;
  late DateTime _openedOn = dateOnly(
    widget.initial?.openedOn ?? ref.read(clockProvider)(),
  );
  late DateTime? _dueOn = widget.initial?.dueOn;
  late int? _accountId = widget.initial?.accountId;
  List<String> _people = const [];
  bool _paidForMe = false;
  int? _categoryId;
  List<Category> _categories = const [];
  final _personFocus = FocusNode();
  final _amountFocus = FocusNode();
  final _scroll = ScrollController();
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  /// Someone paid a bill for me: only for a new loan of money I took.
  bool get _isPaidForMe =>
      _paidForMe && !_isEditing && _direction == DebtDirection.borrowed;

  List<Category> get _expenseCategories => flattenCategoryTree(
    buildCategoryTree([
      for (final c in _categories)
        if (c.type == CategoryType.expense && !c.isArchived) c,
    ]),
  );

  /// The account the two entries of a bill paid for me go on: the default one,
  /// or the first open one.
  AccountWithBalance? _paidForMeAccount(List<AccountWithBalance> accounts) {
    final open = [
      for (final a in accounts)
        if (!a.account.isArchived) a,
    ];
    final preferred = ref.read(preferencesProvider).defaultAccountId;
    return open.where((a) => a.account.id == preferred).firstOrNull ??
        open.firstOrNull;
  }

  Future<void> _chooseCategory() async {
    final pick = await showCategoryPicker(
      context,
      title: tr('Expense category'),
      categories: _expenseCategories,
      selectedId: _categoryId,
      allowAdd: false,
    );
    if (pick case CategoryPicked(:final id) when mounted) {
      setState(() => _categoryId = id);
    }
  }

  /// The kind of loan is fixed once a payment was made: it went one way.
  bool get _kindLocked => _isEditing && widget.paid > 0;

  @override
  void initState() {
    super.initState();
    ref.read(debtsRepositoryProvider).knownPeople().then((people) {
      if (mounted) setState(() => _people = people);
    });
    ref.read(categoriesRepositoryProvider).getCategories().then((all) {
      if (mounted) setState(() => _categories = all);
    });
  }

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    _personFocus.dispose();
    _amountFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDay(DateTime initial) {
    final today = dateOnly(ref.read(clockProvider)());
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year + 20),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final paidForMeAccount = _paidForMeAccount(
      ref.read(accountsProvider(true)).value ?? const [],
    );
    if (_isPaidForMe && _categoryId == null) {
      setState(() => _error = tr('Choose a category.'));
      return;
    }
    if (_isPaidForMe && paidForMeAccount == null) {
      setState(() => _error = tr('Add an account first'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final repository = ref.read(debtsRepositoryProvider);
    final now = ref.read(clockProvider)();
    final initial = widget.initial;
    try {
      if (initial != null) {
        await repository.updateDebt(
          initial.id,
          person: _person.text,
          direction: _direction,
          amount: parseTakaToPoisha(_amount.text)!,
          // The time of day stays when the day was not changed.
          openedOn: _openedOn == dateOnly(initial.openedOn)
              ? initial.openedOn
              : combineDayWithTime(_openedOn, now),
          dueOn: _dueOn,
          note: _note.text,
          accountId: _accountId,
        );
      } else if (_isPaidForMe) {
        await ref
            .read(paidForMeProvider)
            .record(
              person: _person.text,
              amount: parseTakaToPoisha(_amount.text)!,
              accountId: paidForMeAccount!.account.id,
              categoryId: _categoryId!,
              date: combineDayWithTime(_openedOn, now),
              dueOn: _dueOn,
              note: _note.text,
            );
      } else {
        await repository.createDebt(
          person: _person.text,
          direction: _direction,
          amount: parseTakaToPoisha(_amount.text)!,
          openedOn: combineDayWithTime(_openedOn, now),
          dueOn: _dueOn,
          note: _note.text,
          accountId: _accountId,
        );
      }
      // A due day sets a reminder, which needs the person's say-so.
      if (_dueOn != null && _dueOn != initial?.dueOn) {
        await ref.read(reminderSchedulerProvider).requestPermission();
      }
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

  Widget _paidForMeFields(ThemeData theme, AccountWithBalance? account) {
    final byId = {for (final c in _categories) c.id: c};
    final selected = byId[_categoryId];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          key: const ValueKey('paid-for-me-category'),
          onTap: _chooseCategory,
          borderRadius: Corners.small,
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: tr('Expense category'),
              suffixIcon: const Icon(Icons.unfold_more),
            ),
            child: Text(
              selected == null
                  ? tr('Choose a category')
                  : categoryPathLabel(selected, byId),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (account != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              tr('Noted on {account}. Its balance does not change.', {
                'account': account.account.name,
              }),
              key: const ValueKey('paid-for-me-account'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  /// What is still missing, in the order of the form.
  FormStep? get _next {
    if (_person.text.trim().isEmpty) {
      return FormStep(
        tr('Write the name'),
        () => goToField(_personFocus, top: _scroll),
        quiet: true,
      );
    }
    if ((parseTakaToPoisha(_amount.text) ?? 0) <= 0) {
      return FormStep(
        tr('Write the amount'),
        () => goToField(_amountFocus, top: _scroll),
      );
    }
    if (_isPaidForMe && _categoryId == null) {
      return FormStep(tr('Choose a category'), _chooseCategory);
    }
    return null;
  }

  /// What saving does, in one sentence. Nothing when editing: part of the loan
  /// may be paid already.
  String? _sentence(List<AccountWithBalance> accounts) {
    if (_isEditing) return null;
    final values = {
      'name': _person.text.trim(),
      'amount': formatPoisha(parseTakaToPoisha(_amount.text) ?? 0),
      'account':
          accounts
              .where((a) => a.account.id == _accountId)
              .firstOrNull
              ?.account
              .name ??
          '',
    };
    if (_isPaidForMe) {
      return tr(
        '{amount} is noted as your expense, and you owe {name}.',
        values,
      );
    }
    final lent = _direction == DebtDirection.lent;
    if (_accountId == null) {
      return lent
          ? tr('{name} will owe you {amount}.', values)
          : tr('You will owe {name} {amount}.', values);
    }
    return lent
        ? tr('{amount} leaves {account}, and {name} owes you.', values)
        : tr('{amount} goes into {account}, and you owe {name}.', values);
  }

  /// What the text fields held on opening, to tell if anything was typed.
  late final _snapshot = TextSnapshot([_person, _amount, _note]);

  @override
  Widget build(BuildContext context) =>
      DiscardGuard(snapshot: _snapshot, child: _buildForm(context));

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    final all =
        ref.watch(accountsProvider(true)).value ?? const <AccountWithBalance>[];
    // Archived accounts cannot be chosen, except the one this loan uses now.
    final accounts = [
      for (final a in all)
        if (!a.account.isArchived || a.account.id == widget.initial?.accountId)
          a,
    ];
    final typed = _person.text.trim().toLowerCase();
    final suggestions = [
      for (final name in _people)
        if (name.toLowerCase() != typed) name,
    ].take(6).toList();
    final lent = _direction == DebtDirection.lent;
    final initial = widget.initial;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? tr('Edit loan') : tr('New loan')),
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
                  LoanScene(
                    key: const ValueKey('loan-scene'),
                    person: _person.text,
                    amount: parseTakaToPoisha(_amount.text),
                    lent: lent,
                    color: lent
                        ? context.financeColors.income
                        : context.financeColors.warning,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _DirectionTile(
                          key: const ValueKey('direction-lent'),
                          icon: Icons.call_made,
                          title: tr('I gave money'),
                          subtitle: tr('They will pay me back'),
                          selected: lent,
                          enabled: !_kindLocked,
                          onTap: () =>
                              setState(() => _direction = DebtDirection.lent),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DirectionTile(
                          key: const ValueKey('direction-borrowed'),
                          icon: Icons.call_received,
                          title: tr('I took money'),
                          subtitle: tr('I will pay it back'),
                          selected: !lent,
                          enabled: !_kindLocked,
                          onTap: () => setState(
                            () => _direction = DebtDirection.borrowed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_kindLocked)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        tr('This cannot change once something is paid.'),
                        key: const ValueKey('kind-locked'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _person,
                    key: const ValueKey('loan-person'),
                    focusNode: _personFocus,
                    onEditingComplete: _amountFocus.requestFocus,
                    autofocus: !_isEditing && widget.initialPerson == null,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        DebtsRepository.maxPersonLength,
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: lent
                          ? tr('Who did you give it to?')
                          : tr('Who did you take it from?'),
                    ),
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? tr('Enter a name')
                        : null,
                  ),
                  if (suggestions.isNotEmpty && !_isEditing)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          for (final name in suggestions)
                            ActionChip(
                              key: ValueKey('person-$name'),
                              label: Text(name),
                              onPressed: () => setState(() {
                                _person.value = TextEditingValue(
                                  text: name,
                                  selection: TextSelection.collapsed(
                                    offset: name.length,
                                  ),
                                );
                              }),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  MoneyFormField(
                    controller: _amount,
                    focusNode: _amountFocus,
                    label: tr('Amount'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  if (!lent && !_isEditing)
                    SwitchListTile(
                      key: const ValueKey('paid-for-me'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(tr('They paid a bill for me')),
                      subtitle: Text(
                        tr('It counts as my expense, and I owe them.'),
                      ),
                      value: _paidForMe,
                      onChanged: (on) => setState(() {
                        _paidForMe = on;
                        _error = null;
                      }),
                    ),
                  if (_isPaidForMe)
                    _paidForMeFields(theme, _paidForMeAccount(accounts))
                  else
                    LoanAccountField(
                      accounts: accounts,
                      accountId: _accountId,
                      moneyIn: !lent,
                      amount: parseTakaToPoisha(_amount.text),
                      preferredId: ref
                          .read(preferencesProvider)
                          .defaultAccountId,
                      alreadyApplied: initial?.accountId == null
                          ? null
                          : (
                              accountId: initial!.accountId!,
                              change: initial.direction == DebtDirection.lent
                                  ? -initial.amount
                                  : initial.amount,
                            ),
                      onChanged: (id) => setState(() => _accountId = id),
                    ),
                  // Closed at first: most loans need only the three above.
                  Theme(
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      key: const ValueKey('more-details'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      initiallyExpanded:
                          _isEditing &&
                          (_dueOn != null || _note.text.isNotEmpty),
                      title: Text(tr('More details')),
                      subtitle: Text(
                        tr('Date, pay back date, note'),
                        style: theme.textTheme.bodySmall,
                      ),
                      children: [
                        DayField(
                          label: tr('Date'),
                          value: _openedOn,
                          onPick: () async {
                            final day = await _pickDay(_openedOn);
                            if (day != null && mounted) {
                              setState(() => _openedOn = dateOnly(day));
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        DayField(
                          label: tr('Pay back date (optional)'),
                          value: _dueOn,
                          onPick: () async {
                            final day = await _pickDay(_dueOn ?? _openedOn);
                            if (day != null && mounted) {
                              setState(() => _dueOn = dateOnly(day));
                            }
                          },
                          onClear: () => setState(() => _dueOn = null),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _note,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(labelText: tr('Note')),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          FormSaveBar(
            next: _next,
            sentence: _sentence(accounts),
            error: _error,
            saving: _saving,
            saveLabel: _isEditing ? tr('Save changes') : tr('Add loan'),
            onSave: _save,
          ),
        ],
      ),
    );
  }
}

/// One of the two big choices: money I gave, or money I took.
class _DirectionTile extends StatelessWidget {
  const _DirectionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.small,
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: Corners.small,
          child: Opacity(
            opacity: enabled || selected ? 1 : 0.5,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20),
                  const SizedBox(height: 8),
                  Text(title, style: theme.textTheme.titleSmall),
                  Text(subtitle, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
