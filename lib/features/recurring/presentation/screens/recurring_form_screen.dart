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
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/discard_guard.dart';
import 'package:hishab/core/widgets/form_save_bar.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_picker_sheet.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/categories/presentation/widgets/category_avatar.dart';
import 'package:hishab/features/categories/presentation/widgets/category_picker_sheet.dart';
import 'package:hishab/features/debts/presentation/widgets/day_field.dart';
import 'package:hishab/features/recurring/data/recurring_repository.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/recurring/presentation/providers/recurring_providers.dart';
import 'package:hishab/features/recurring/presentation/screens/recurring_screen.dart';
import 'package:hishab/features/recurring/presentation/widgets/due_recurring_card.dart';
import 'package:hishab/features/recurring/presentation/widgets/recurring_scene.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/masked_amount.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// Adds a recurring item, or edits the one with [ruleId].
class RecurringFormScreen extends ConsumerWidget {
  const RecurringFormScreen({this.ruleId, super.key});

  final int? ruleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ruleId;
    if (id == null) return const _RecurringForm();
    final rules = ref.watch(recurringRulesProvider);
    return rules.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(tr('Edit recurring'))),
        body: const LoadingView(),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: Text(tr('Edit recurring'))),
        body: ErrorView(
          message: describeError(error),
          onRetry: () => ref.invalidate(recurringRulesProvider),
        ),
      ),
      data: (list) {
        final rule = list.where((r) => r.id == id).firstOrNull;
        return rule == null
            ? Scaffold(
                appBar: AppBar(title: Text(tr('Edit recurring'))),
                body: ErrorView(
                  message: tr('This recurring item no longer exists.'),
                ),
              )
            : _RecurringForm(initial: rule);
      },
    );
  }
}

class _RecurringForm extends ConsumerStatefulWidget {
  const _RecurringForm({this.initial});

  final RecurringRule? initial;

  @override
  ConsumerState<_RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends ConsumerState<_RecurringForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _amount = TextEditingController(
    text: widget.initial == null ? '' : poishaToInput(widget.initial!.amount),
  );
  late TransactionType _type = widget.initial?.type ?? TransactionType.expense;
  late RecurrenceFrequency _frequency =
      widget.initial?.frequency ?? RecurrenceFrequency.monthly;
  late DateTime _start =
      widget.initial?.startDate ?? dateOnly(ref.read(clockProvider)());
  late DateTime? _end = widget.initial?.endDate;
  late bool _autoAdd = widget.initial?.autoAdd ?? false;
  late bool _remind = widget.initial?.remind ?? true;

  /// Whether the days of the schedule already gone are counted (added, or
  /// left waiting). Off: it starts from its first day still to come.
  bool _countGone = false;

  int get _firstWeekday => ref.read(preferencesProvider).weekStart.weekday;

  /// The days already gone that saving would bring in: for a new rule, or
  /// when the first day or how often changes, and only the ones after what
  /// was already added or skipped. Zero otherwise.
  int _goneDays(DateTime today) {
    final initial = widget.initial;
    final restarts =
        initial == null ||
        _start != initial.startDate ||
        _frequency != initial.frequency;
    if (!restarts) return 0;
    return daysGone(
      _start,
      _frequency,
      today,
      from: nextDueOnSave(
        old: initial,
        start: _start,
        frequency: _frequency,
        firstWeekday: _firstWeekday,
      ),
    );
  }

  /// The day the rule waits for once saved.
  DateTime _nextDue(DateTime today) => nextDueOnSave(
    old: widget.initial,
    start: _start,
    frequency: _frequency,
    countFrom: _countGone ? null : today,
    firstWeekday: _firstWeekday,
  );

  int? _accountId;
  int? _categoryId;
  List<Category> _categories = const [];
  final _titleFocus = FocusNode();
  final _amountFocus = FocusNode();
  final _scroll = ScrollController();
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  /// An income opened while income is hidden: its amount stays covered until
  /// the eye is tapped.
  late bool _masked =
      widget.initial?.type == TransactionType.income &&
      ref.read(preferencesProvider).incomeCovered;

  @override
  void initState() {
    super.initState();
    _accountId = widget.initial?.accountId;
    _categoryId = widget.initial?.categoryId;
    ref
        .read(categoriesRepositoryProvider)
        .getCategories(includeArchived: true)
        .then((all) {
          if (mounted) setState(() => _categories = all);
        });
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _titleFocus.dispose();
    _amountFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The categories of the chosen type that can be picked, in tree order. The
  /// one the rule already has stays even if it was archived.
  List<Category> get _options => flattenCategoryTree(
    buildCategoryTree([
      for (final c in _categories)
        if (c.type == _type.categoryType &&
            (!c.isArchived || c.id == _categoryId))
          c,
    ]),
  );

  Future<void> _chooseCategory() async {
    final pick = await showCategoryPicker(
      context,
      title: _type == TransactionType.income
          ? tr('Income category')
          : tr('Expense category'),
      categories: _options,
      selectedId: _categoryId,
      allowAdd: false,
    );
    if (pick case CategoryPicked(:final id) when mounted) {
      setState(() => _categoryId = id);
    }
  }

  Future<void> _pickDay(
    DateTime initial,
    ValueChanged<DateTime> onPicked, {
    DateTime? first,
  }) async {
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first ?? DateTime(2000),
      lastDate: DateTime(dateOnly(ref.read(clockProvider)()).year + 30),
    );
    if (day != null && mounted) setState(() => onPicked(dateOnly(day)));
  }

  Future<void> _setRemind(bool value) async {
    setState(() => _remind = value);
    if (!value) return;
    final allowed = await ref
        .read(reminderSchedulerProvider)
        .requestPermission();
    if (!allowed && mounted) {
      ScaffoldMessenger.of(context).showMessage(
        tr(
          'Notifications are off for Taka Gelo Koi. Turn them on in the phone settings to get reminders.',
        ),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final today = dateOnly(ref.read(clockProvider)());
    final accountId = _accountId;
    final categoryId = _categoryId;
    if (accountId == null) {
      setState(() => _error = tr('Choose an account.'));
      return;
    }
    if (categoryId == null) {
      setState(() => _error = tr('Choose a category.'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final repository = ref.read(recurringRepositoryProvider);
    try {
      if (_isEditing) {
        await repository.updateRule(
          widget.initial!.id,
          title: _title.text,
          type: _type,
          amount: parseTakaToPoisha(_amount.text)!,
          accountId: accountId,
          categoryId: categoryId,
          frequency: _frequency,
          startDate: _start,
          endDate: _end,
          autoAdd: _autoAdd,
          remind: _remind,
          countFrom: _countGone ? null : today,
          firstWeekday: _firstWeekday,
        );
      } else {
        await repository.createRule(
          title: _title.text,
          type: _type,
          amount: parseTakaToPoisha(_amount.text)!,
          accountId: accountId,
          categoryId: categoryId,
          frequency: _frequency,
          startDate: _start,
          endDate: _end,
          autoAdd: _autoAdd,
          remind: _remind,
          countFrom: _countGone ? null : today,
        );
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

  Future<void> _chooseAccount(List<AccountWithBalance> accounts) async {
    final id = await showAccountPicker(
      context,
      title: tr('Choose an account'),
      accounts: [for (final a in accounts) a.account],
      balances: {for (final a in accounts) a.account.id: a.balance},
      selectedId: _accountId,
    );
    if (id != null && mounted) setState(() => _accountId = id);
  }

  /// What is still missing, in the order of the form.
  FormStep? _next(List<AccountWithBalance> accounts) {
    if (_title.text.trim().isEmpty) {
      return FormStep(
        tr('Write the name'),
        () => goToField(_titleFocus, top: _scroll),
        quiet: true,
      );
    }
    if ((parseTakaToPoisha(_amount.text) ?? 0) <= 0) {
      return FormStep(
        tr('Write the amount'),
        () => goToField(_amountFocus, top: _scroll),
      );
    }
    if (_categoryId == null) {
      return FormStep(tr('Choose a category'), _chooseCategory);
    }
    if (_accountId == null && accounts.isNotEmpty) {
      return FormStep(tr('Choose account'), () => _chooseAccount(accounts));
    }
    return null;
  }

  /// The amount as it may be shown: an income can be covered.
  String get _amountShown => _masked
      ? hiddenAmountText
      : formatPoisha(parseTakaToPoisha(_amount.text) ?? 0);

  /// The next three days it comes on, or fewer when it ends before.
  List<DateTime> _nextDays(DateTime today) {
    final days = <DateTime>[];
    var day = _nextDue(today);
    while (days.length < 3 && !(_end?.isBefore(day) ?? false)) {
      days.add(day);
      day = nextOccurrence(day, _frequency, _start);
    }
    return days;
  }

  /// What saving sets going, in one sentence.
  String? _sentence(List<AccountWithBalance> accounts, DateTime today) {
    final account = accounts
        .where((a) => a.account.id == _accountId)
        .firstOrNull;
    if (account == null) return null;
    final values = {
      'amount': _amountShown,
      'account': account.account.name,
      'date': dueDayText(_nextDue(today), today),
    };
    final income = _type == TransactionType.income;
    return switch (_frequency) {
      RecurrenceFrequency.weekly =>
        income
            ? tr(
                'Every week {amount} comes into {account}, next on {date}.',
                values,
              )
            : tr(
                'Every week {amount} goes out of {account}, next on {date}.',
                values,
              ),
      RecurrenceFrequency.monthly =>
        income
            ? tr(
                'Every month {amount} comes into {account}, next on {date}.',
                values,
              )
            : tr(
                'Every month {amount} goes out of {account}, next on {date}.',
                values,
              ),
      RecurrenceFrequency.yearly =>
        income
            ? tr(
                'Every year {amount} comes into {account}, next on {date}.',
                values,
              )
            : tr(
                'Every year {amount} goes out of {account}, next on {date}.',
                values,
              ),
    };
  }

  /// What the text fields held on opening, to tell if anything was typed.
  late final _snapshot = TextSnapshot([_title, _amount]);

  @override
  Widget build(BuildContext context) =>
      DiscardGuard(snapshot: _snapshot, child: _buildForm(context));

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final accounts =
        ref.watch(accountsProvider(false)).value ??
        const <AccountWithBalance>[];
    final byId = {for (final c in _categories) c.id: c};
    final selected = byId[_categoryId];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? tr('Edit recurring') : tr('New recurring')),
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
                  RecurringScene(
                    title: _title.text,
                    amount: _amountShown,
                    days: _nextDays(today),
                    color: _type == TransactionType.income
                        ? context.financeColors.income
                        : context.financeColors.expense,
                    onColor: theme.colorScheme.surface,
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<TransactionType>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: TransactionType.expense,
                        label: Text(tr('Expense')),
                      ),
                      ButtonSegment(
                        value: TransactionType.income,
                        label: Text(tr('Income')),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (selection) => setState(() {
                      _type = selection.first;
                      _categoryId = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _title,
                    focusNode: _titleFocus,
                    textInputAction: TextInputAction.next,
                    onEditingComplete: _amountFocus.requestFocus,
                    onChanged: (_) => setState(() {}),
                    autofocus: !_isEditing,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        RecurringRepository.maxTitleLength,
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: tr('Name'),
                      hintText: tr('House rent, salary, internet bill'),
                    ),
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? tr('Enter a name')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  if (_masked)
                    MaskedAmount(onShow: () => setState(() => _masked = false))
                  else
                    MoneyFormField(
                      controller: _amount,
                      focusNode: _amountFocus,
                      label: tr('Amount'),
                      onChanged: (_) => setState(() {}),
                    ),
                  const SizedBox(height: 16),
                  InkWell(
                    key: const ValueKey('recurring-category'),
                    onTap: _chooseCategory,
                    borderRadius: Corners.small,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: tr('Category'),
                        suffixIcon: const Icon(Icons.unfold_more),
                      ),
                      child: Row(
                        children: [
                          if (selected != null) ...[
                            CategoryAvatar(
                              icon: selected.icon,
                              color: selected.color,
                              radius: 12,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              selected == null
                                  ? tr('Choose a category')
                                  : categoryPathLabel(selected, byId),
                              key: const ValueKey('recurring-category-value'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int?>(
                    key: ValueKey('recurring-account-$_accountId'),
                    initialValue:
                        accounts.any((a) => a.account.id == _accountId)
                        ? _accountId
                        : null,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: tr('Account')),
                    items: [
                      for (final item in accounts)
                        DropdownMenuItem<int?>(
                          value: item.account.id,
                          child: Text(item.account.name),
                        ),
                    ],
                    onChanged: (value) => setState(() => _accountId = value),
                  ),
                  const SizedBox(height: 16),
                  Text(tr('How often'), style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final frequency in RecurrenceFrequency.values)
                        ChoiceChip(
                          key: ValueKey('frequency-${frequency.name}'),
                          showCheckmark: false,
                          label: Text(frequencyText(frequency)),
                          selected: _frequency == frequency,
                          onSelected: (_) =>
                              setState(() => _frequency = frequency),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DayField(
                    label: tr('Starts on (the first date)'),
                    value: _start,
                    onPick: () => _pickDay(_start, (day) => _start = day),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                    child: Text(
                      switch (_frequency) {
                        RecurrenceFrequency.weekly => tr(
                          'It comes every week from this date.',
                        ),
                        RecurrenceFrequency.monthly => tr(
                          'It comes every month from this date.',
                        ),
                        RecurrenceFrequency.yearly => tr(
                          'It comes every year from this date.',
                        ),
                      },
                      key: const ValueKey('start-hint'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                    child: Text(
                      tr('Next one: {date}', {
                        'date': dueDayText(_nextDue(today), today),
                      }),
                      key: const ValueKey('next-due-preview'),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  if (_goneDays(today) case final gone when gone > 0)
                    CheckboxListTile(
                      key: const ValueKey('count-days-gone'),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _countGone,
                      onChanged: (value) =>
                          setState(() => _countGone = value ?? false),
                      title: Text(
                        tr('Count the days already gone ({n})', {'n': gone}),
                      ),
                      subtitle: Text(
                        _countGone
                            ? (_autoAdd
                                  ? tr('They are added at once.')
                                  : tr('They wait in "Due now".'))
                            : tr('Left off, they are skipped.'),
                      ),
                    ),
                  const SizedBox(height: 16),
                  DayField(
                    label: tr('Ends on (optional)'),
                    value: _end,
                    onPick: () => _pickDay(
                      _end ?? _start,
                      (day) => _end = day,
                      first: _start,
                    ),
                    onClear: () => setState(() => _end = null),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    key: const ValueKey('auto-add'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr('Add it by itself when it is due')),
                    subtitle: Text(
                      tr(
                        'Otherwise it waits in "Due now" for you to add or skip.',
                      ),
                    ),
                    value: _autoAdd,
                    onChanged: (value) => setState(() => _autoAdd = value),
                  ),
                  SwitchListTile(
                    key: const ValueKey('remind'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr('Remind me on the day')),
                    subtitle: Text(
                      _autoAdd
                          ? tr(
                              'A notification at 9 in the morning: opening '
                              'Taka Gelo Koi then adds it.',
                            )
                          : tr('A notification at 9 in the morning.'),
                    ),
                    value: _remind,
                    onChanged: _setRemind,
                  ),
                ],
              ),
            ),
          ),
          FormSaveBar(
            next: _next(accounts),
            sentence: _sentence(accounts, today),
            error: _error,
            saving: _saving,
            saveLabel: _isEditing ? tr('Save changes') : tr('Add recurring'),
            onSave: _save,
          ),
        ],
      ),
    );
  }
}
