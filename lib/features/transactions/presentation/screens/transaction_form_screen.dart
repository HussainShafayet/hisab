import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/net/rate_service.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/date_labels.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/amount_shift.dart';
import 'package:hishab/core/widgets/discard_guard.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/rate_credit.dart';
import 'package:hishab/core/widgets/save_tick.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/core/widgets/time_picking.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_card.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_picker_sheet.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/categories/presentation/widgets/category_avatar.dart';
import 'package:hishab/features/categories/presentation/widgets/category_picker_sheet.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/masked_amount.dart';
import 'package:hishab/features/tags/domain/tag.dart';
import 'package:hishab/features/tags/presentation/providers/tags_providers.dart';
import 'package:hishab/features/tags/presentation/widgets/tag_name_dialog.dart';
import 'package:hishab/features/transactions/data/form_draft_store.dart';
import 'package:hishab/features/transactions/data/note_queries.dart';
import 'package:hishab/features/transactions/data/sms_memory.dart';
import 'package:hishab/features/transactions/domain/amount_calculator.dart';
import 'package:hishab/features/transactions/domain/balance_preview.dart';
import 'package:hishab/features/transactions/domain/batch_rows.dart';
import 'package:hishab/features/transactions/domain/entry_step.dart';
import 'package:hishab/features/transactions/domain/expense_split.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/form_draft.dart';
import 'package:hishab/features/transactions/domain/note_suggestion.dart';
import 'package:hishab/features/transactions/domain/quick_entry.dart';
import 'package:hishab/features/transactions/domain/sms_duplicate.dart';
import 'package:hishab/features/transactions/domain/sms_entry.dart';
import 'package:hishab/features/transactions/domain/sms_plan.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/providers/transactions_providers.dart';
import 'package:hishab/features/transactions/presentation/screens/add_several_screen.dart';
import 'package:hishab/features/transactions/presentation/screens/split_expense_screen.dart';
import 'package:hishab/features/transactions/presentation/widgets/amount_keypad.dart';
import 'package:hishab/features/transactions/presentation/widgets/amount_text_formatter.dart';
import 'package:hishab/features/transactions/presentation/widgets/entry_standing.dart';
import 'package:hishab/features/transactions/presentation/widgets/money_path.dart';
import 'package:hishab/features/transactions/presentation/widgets/quick_type_bar.dart';
import 'package:hishab/features/transactions/presentation/widgets/receipt_field.dart';
import 'package:hishab/features/transactions/presentation/widgets/transaction_actions.dart';
import 'package:intl/intl.dart';

/// Adds a transaction, edits the one with [editId], or adds a copy of the one
/// with [duplicateId] (same details, dated today). With [payCardId] it starts
/// as a transfer to that credit card, for [payAmount] (the bill).
class TransactionFormScreen extends ConsumerWidget {
  const TransactionFormScreen({
    this.editId,
    this.duplicateId,
    this.payCardId,
    this.payAmount,
    this.payUsd,
    this.prefillAmount,
    this.prefillNote,
    this.startAccountId,
    this.startCategoryId,
    this.suggestCategory,
    this.startType,
    super.key,
  });

  final int? editId;
  final int? duplicateId;
  final int? payCardId;
  final int? payAmount;

  /// The dollars still due on the card, in US cents, for "Pay bill".
  final int? payUsd;

  /// An amount (poisha) and a note to start a new transaction with, like the
  /// total of the bazar list.
  final int? prefillAmount;
  final String? prefillNote;

  /// A new transaction starts on this account and as this type (from an
  /// account's own page).
  final int? startAccountId;

  /// A new transaction starts in this category (a card's fee, say).
  final int? startCategoryId;

  /// The (English) name of a fee category that is not there yet: the form
  /// offers to make it and take it.
  final String? suggestCategory;
  final TransactionType? startType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (editId: editId, duplicateId: duplicateId);
    final title = Text(
      editId == null ? tr('Add transaction') : tr('Edit transaction'),
    );

    return ref
        .watch(transactionFormDataProvider(args))
        .when(
          // The options reload after a new category or account was made from
          // the form. The form stays put (what was typed is kept) and just
          // gets the new options.
          skipLoadingOnReload: true,
          loading: () => Scaffold(
            appBar: AppBar(title: title),
            body: const LoadingView(),
          ),
          error: (error, _) => Scaffold(
            appBar: AppBar(title: title),
            body: ErrorView(
              message: describeError(error),
              onRetry: () => ref.invalidate(transactionFormDataProvider(args)),
            ),
          ),
          data: (data) => _TransactionForm(
            args: args,
            data: data,
            payCardId: payCardId,
            payAmount: payAmount,
            payUsd: payUsd,
            prefillAmount: prefillAmount,
            prefillNote: prefillNote,
            startAccountId: startAccountId,
            startCategoryId: startCategoryId,
            suggestCategory: suggestCategory,
            startType: startType,
          ),
        );
  }
}

class _TransactionForm extends ConsumerStatefulWidget {
  const _TransactionForm({
    required this.args,
    required this.data,
    this.payCardId,
    this.payAmount,
    this.payUsd,
    this.prefillAmount,
    this.prefillNote,
    this.startAccountId,
    this.startCategoryId,
    this.suggestCategory,
    this.startType,
  });

  final int? startAccountId;

  /// A new transaction starts in this category (a card's fee, say).
  final int? startCategoryId;

  /// The (English) name of a fee category that is not there yet: the form
  /// offers to make it and take it.
  final String? suggestCategory;
  final TransactionType? startType;

  final TransactionFormArgs args;
  final TransactionFormData data;
  final int? payCardId;
  final int? payAmount;
  final int? payUsd;
  final int? prefillAmount;
  final String? prefillNote;

  @override
  ConsumerState<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<_TransactionForm> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _fee = TextEditingController();

  /// The dollars behind an entry (see [_dollarAccount]).
  final _usd = TextEditingController();

  /// Whether the dollar box is open. Most entries are in taka alone, so it
  /// stays folded behind a button until it is asked for, or until the entry
  /// already has dollars.
  bool _dollarsOpen = false;
  final _amountFocus = FocusNode();
  final _noteFocus = FocusNode();
  final _feeFocus = FocusNode();
  final _usdFocus = FocusNode();

  late TransactionType _type;
  int? _categoryId;

  /// The fee category the form offers to make, till it is made or another
  /// category is chosen.
  String? _suggestCategory;
  int? _accountId;
  int? _toAccountId;

  /// The trip or event of an income or expense.
  int? _tagId;

  /// How an expense felt afterwards, if the person says.
  Feeling? _feeling;

  /// The photo of the receipt, and whether it was changed here.
  Uint8List? _receipt;
  bool _receiptChanged = false;

  /// The parts, when this expense is split over categories.
  List<SplitPart>? _split;
  late DateTime _day;

  /// The clock time chosen by hand. Null means "now" for a new transaction.
  TimeOfDay? _time;

  /// The one-line entry was asked for.
  bool _lineOpen = false;

  /// The form came back after the app was closed behind the camera: what is on
  /// it is not saved, so leaving asks.
  bool _broughtBack = false;

  /// Whether the amount is typed with the calculator keypad, so it can be a
  /// sum like `1200+350`. Otherwise it is a plain number typed on the keyboard.
  bool _calculator = false;

  /// Whether the calculator keypad is on screen. It opens for a new entry and
  /// closes when a category, an account or the date is being chosen, so the
  /// rest of the form is in view; tapping the amount opens it again.
  bool _keypadOpen = false;

  /// Whether the extra fields (trip or event, feeling) are shown.
  bool _moreOpen = false;
  bool _saving = false;
  String? _error;

  /// Fetching today's dollar rate, and what it said.
  bool _fetchingRate = false;
  String? _rateNote;

  /// The rate "Use today's rate" fetched for this entry, and the taka it last
  /// filled. The taka follows the dollars while it still shows that (or is
  /// empty): a taka typed by hand, such as what the bank charged, is left.
  double? _rate;
  String? _ratedAmount;

  /// The dollars and the taka of the entry being changed or copied.
  int? _savedUsd;
  String? _savedTaka;

  /// An income opened to change or copy while income is hidden: its amount
  /// stays covered until the eye is tapped.
  bool _masked = false;

  /// Confirms "Save & new". Shown inline instead of as a snack bar, because a
  /// snack bar would cover the Save buttons.
  String? _notice;

  /// What kind of SMS filled the form (`SmsEntry.source`), and whether the
  /// service's account is the transfer's second one. When the entry is saved,
  /// the account the person ended with is remembered for that kind.
  String? _smsSource;
  bool _smsWalletIsTo = false;

  bool get _isEditing => widget.args.editId != null;
  bool get _isAdding => widget.data.source == null;
  TransactionFormData get _data => widget.data;

  @override
  void initState() {
    super.initState();
    final source = _data.source;
    final options = _data.options;
    final now = ref.read(clockProvider)();

    _type = source?.type ?? TransactionType.expense;
    // A new transaction starts with the calculator when Settings say so.
    _calculator =
        _isAdding &&
        ref.read(preferencesProvider).amountEntry == AmountEntry.calculator;
    _masked =
        source != null &&
        source.type == TransactionType.income &&
        ref.read(preferencesProvider).incomeCovered;
    _keypadOpen = _calculator && !_masked;
    _amount.text = source == null ? '' : poishaToInput(source.amount);
    _note.text = source?.note ?? '';
    _tagId = source?.tagId;
    _feeling = source?.feeling;
    final hasReceipt = _isEditing && (source?.hasReceipt ?? false);
    _moreOpen = _tagId != null || _feeling != null || hasReceipt;
    if (hasReceipt) _loadReceipt();
    final usd = source?.usdAmount;
    _usd.text = usd == null ? '' : poishaToInput(usd);
    _savedUsd = usd;
    _savedTaka = usd == null ? null : _amount.text;
    _dollarsOpen = usd != null;
    _day = dateOnly(_isEditing ? source!.date : now);
    if (_isEditing) _time = TimeOfDay.fromDateTime(source!.date);

    // When copying, only reuse an account or category that can still be used.
    bool usableAccount(int? id) =>
        id != null &&
        options.accounts.any(
          (a) => a.id == id && (_isEditing || !a.isArchived),
        );
    bool usableCategory(int? id) =>
        id != null &&
        options
            .categoriesFor(_type)
            .any((c) => c.id == id && (_isEditing || !c.isArchived));

    _accountId = usableAccount(source?.accountId)
        ? source!.accountId
        : options.defaultAccountId;
    _toAccountId = usableAccount(source?.toAccountId)
        ? source!.toAccountId
        : null;
    _categoryId = usableCategory(source?.categoryId)
        ? source!.categoryId
        : null;

    // "Pay bill" on a credit card: a transfer into the card.
    final card = widget.payCardId;
    if (_isAdding && card != null && usableAccount(card)) {
      _type = TransactionType.transfer;
      _toAccountId = card;
      if (_accountId == card) {
        _accountId = options.accounts
            .where((a) => a.id != card && !a.isArchived)
            .firstOrNull
            ?.id;
      }
      final owed = widget.payAmount;
      if (owed != null && owed > 0) _amount.text = poishaToInput(owed);
      final dollars = widget.payUsd;
      if (dollars != null && dollars > 0) {
        _usd.text = poishaToInput(dollars);
        _dollarsOpen = true;
      }
    }

    final prefill = widget.prefillAmount;
    if (_isAdding && card == null && prefill != null && prefill > 0) {
      _amount.text = poishaToInput(prefill);
    }
    final prefillNote = widget.prefillNote;
    if (_isAdding && prefillNote != null) _note.text = prefillNote;

    // Started from an account's own page.
    final start = widget.startAccountId;
    if (_isAdding && card == null && start != null && usableAccount(start)) {
      _accountId = start;
    }
    final startType = widget.startType;
    if (_isAdding && card == null && startType != null) _type = startType;
    final startCategory = widget.startCategoryId;
    if (_isAdding &&
        card == null &&
        startCategory != null &&
        _data.options
            .categoriesFor(_type)
            .any((category) => category.id == startCategory)) {
      _categoryId = startCategory;
    }
    if (_isAdding && card == null) _suggestCategory = widget.suggestCategory;

    final kept = ref.read(formDraftStoreProvider).take(widget.args.editId);
    if (kept != null) _bringBack(kept.draft, kept.photo);

    for (final node in [_amountFocus, _noteFocus, _feeFocus, _usdFocus]) {
      node.addListener(_onFocusChanged);
    }
  }

  void _onFocusChanged() => setState(() {});

  /// The form as it is now.
  FormDraft _draft() {
    final time = _time;
    return FormDraft(
      savedAt: ref.read(clockProvider)(),
      editId: widget.args.editId,
      type: _type,
      amount: _amount.text,
      note: _note.text,
      fee: _fee.text,
      usd: _usd.text,
      accountId: _accountId,
      toAccountId: _toAccountId,
      categoryId: _categoryId,
      tagId: _tagId,
      feeling: _feeling,
      day: _day,
      minutes: time == null ? null : time.hour * 60 + time.minute,
      split: _split,
      smsSource: _smsSource,
      smsWalletIsTo: _smsWalletIsTo,
      receiptTakenOff: _receiptChanged && _receipt == null,
    );
  }

  /// Fills the form with [draft], and with the [photo] that was taken. An
  /// account or category that is gone is left out.
  void _bringBack(FormDraft draft, Uint8List? photo) {
    int? account(int? id) =>
        _data.options.accounts.any((a) => a.id == id) ? id : null;
    final categories = _data.options.categoriesFor(draft.type);
    bool known(int? id) => categories.any((c) => c.id == id);

    _broughtBack = true;
    _keypadOpen = false;
    _type = draft.type;
    _amount.text = draft.amount;
    _note.text = draft.note;
    _fee.text = draft.fee;
    _usd.text = draft.usd;
    _dollarsOpen = draft.usd.isNotEmpty;
    _accountId = account(draft.accountId) ?? _accountId;
    _toAccountId = account(draft.toAccountId);
    _categoryId = known(draft.categoryId) ? draft.categoryId : null;
    _tagId = draft.tagId;
    _feeling = draft.feeling;
    _day = draft.day;
    final minutes = draft.minutes;
    _time = minutes == null
        ? null
        : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    final split = draft.split;
    _split = split != null && split.every((part) => known(part.categoryId))
        ? split
        : null;
    _smsSource = draft.smsSource;
    _smsWalletIsTo = draft.smsWalletIsTo;
    if (photo != null || draft.receiptTakenOff) {
      _receipt = photo;
      _receiptChanged = true;
    }
    // The photo is there.
    _moreOpen = true;
    _notice = tr('What you were writing is back.');
  }

  /// Fills the form with what the quick-type line understood. What it did not
  /// understand stays as it was.
  void _applyQuick(QuickEntry entry) {
    setState(() {
      _categoryId =
          entry.category?.id ?? (entry.type == _type ? _categoryId : null);
      _type = entry.type;
      final account = entry.account;
      if (account != null) _accountId = account.id;
      final amount = entry.amount;
      if (amount != null) _setAmountText(poishaToInput(amount));
      if (entry.note.isNotEmpty) _note.text = entry.note;
      final day = entry.day;
      if (day != null) _day = day;
      _error = null;
      _notice = tr('Filled in. Check it and save.');
    });
    FocusScope.of(context).unfocus();
  }

  /// Fills the form from the SMS on the clipboard (bKash, Nagad, a bank...).
  /// An SMS that is already in the records (its transaction id is in a note)
  /// is not filled; one that looks like an entry already there is asked about.
  Future<void> _pasteSms() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = (data?.text ?? '').trim();
    final sms = parseSms(text);
    if (!mounted) return;
    if (sms == null) {
      setState(() {
        _notice = null;
        _error = text.isEmpty
            ? tr('Copy the bKash, Nagad or bank SMS first, then tap here.')
            : tr(
                'That does not look like a message about money. Copy the '
                'whole SMS and try again.',
              );
      });
      return;
    }
    final db = ref.read(appDatabaseProvider);
    final repository = ref.read(transactionsRepositoryProvider);
    final remembered = await readSmsAccounts(db);
    if (!mounted) return;
    final plan = planSms(
      sms,
      _data.options.accounts,
      currentAccountId: _accountId,
      remembered: remembered,
    );

    final id = sms.trxId;
    if (id != null) {
      final found = await db.entryWithNote(id);
      if (!mounted) return;
      if (found != null) {
        await _showAlreadyAdded(
          id: found.id,
          amount: found.amount,
          date: found.date.toLocal(),
          accountId: found.accountId,
          note: found.note,
          exact: true,
        );
        return;
      }
    }

    final today = dateOnly(ref.read(clockProvider)());
    final day = sms.date != null && !sms.date!.isAfter(today)
        ? sms.date!
        : today;
    final sameDay = await repository.getBetween(
      day,
      DateTime(day.year, day.month, day.day + 1),
    );
    if (!mounted) return;
    final twin = sameEntryAs(
      sameDay,
      type: plan.type,
      amount: plan.amount,
      accountId: plan.accountId ?? _accountId,
    );
    if (twin != null) {
      final addAnyway = await _showAlreadyAdded(
        id: twin.id,
        amount: twin.amount,
        date: twin.date,
        accountId: twin.accountId,
        note: twin.note,
        exact: false,
      );
      if (addAnyway != true || !mounted) return;
    }
    _applySms(sms, plan);
  }

  String _accountName(int? id) =>
      _data.options.accounts.where((a) => a.id == id).firstOrNull?.name ?? '?';

  /// Says an SMS is (or looks) already added and offers to open that entry.
  /// For a look-alike (not [exact]) the person may add it anyway; true when
  /// they chose that.
  Future<bool?> _showAlreadyAdded({
    required int id,
    required int amount,
    required DateTime date,
    required int accountId,
    required String note,
    required bool exact,
  }) async {
    final now = ref.read(clockProvider)();
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('sms-already-added'),
        title: Text(exact ? tr('Already added') : tr('Maybe already added')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              exact
                  ? tr('This SMS is already in your records:')
                  : tr('An entry like this is already there:'),
            ),
            const SizedBox(height: 8),
            Text(
              '${formatPoisha(amount)} · ${dayLabel(date, now)} · '
              '${_accountName(accountId)}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (note.trim().isNotEmpty) Text(note),
          ],
        ),
        actions: [
          TextButton(
            key: const ValueKey('sms-cancel'),
            onPressed: () => Navigator.pop(context, 'cancel'),
            child: Text(tr('Cancel')),
          ),
          if (!exact)
            TextButton(
              key: const ValueKey('sms-add-anyway'),
              onPressed: () => Navigator.pop(context, 'add'),
              child: Text(tr('Add anyway')),
            ),
          FilledButton(
            key: const ValueKey('sms-open-entry'),
            onPressed: () => Navigator.pop(context, 'open'),
            child: Text(tr('Open it')),
          ),
        ],
      ),
    );
    if (!mounted) return null;
    if (choice == 'open') {
      await context.push(AppRoutes.editTransaction(id));
      return false;
    }
    return choice == 'add';
  }

  void _applySms(SmsEntry sms, SmsPlan plan) {
    final options = _data.options;
    final now = ref.read(clockProvider)();

    // What the SMS says is left, against what the app would show after this.
    final balances = ref.read(accountsProvider(false)).value ?? const [];
    final balanceOf = {for (final b in balances) b.account.id: b.balance};
    final account = plan.balanceAccountId;
    final smsBalance = sms.balance;
    String? balanceNote;
    if (account != null && smsBalance != null && balanceOf[account] != null) {
      final expected = balanceOf[account]! + plan.balanceChange;
      balanceNote = expected == smsBalance
          ? tr('The balance matches the SMS.')
          : tr(
              'The SMS says {sms} is left, the app would show {app}. '
              'Something may be missing.',
              {'sms': formatPoisha(smsBalance), 'app': formatPoisha(expected)},
            );
    }

    final hint = switch (sms.kind) {
      SmsKind.recharge => 'recharge',
      SmsKind.bill => 'bill',
      _ => null,
    };
    final category = hint == null || plan.type != TransactionType.expense
        ? null
        : parseQuickEntry(hint, options, today: dateOnly(now)).category;

    final typeName = switch (plan.type) {
      TransactionType.expense => tr('Expense'),
      TransactionType.income => tr('Income'),
      TransactionType.transfer => tr('Transfer'),
    };
    final name = _accountName(plan.walletId);
    final accountNote = switch (plan.accountSource) {
      SmsAccountSource.named ||
      SmsAccountSource.remembered ||
      SmsAccountSource.matched => tr('Account: {name}.', {'name': name}),
      SmsAccountSource.onlyOne => tr(
        'Account: {name}, your only one of this kind. Check it.',
        {'name': name},
      ),
      SmsAccountSource.unknown => tr(
        'The SMS does not say which account. Choose the account below.',
      ),
    };

    setState(() {
      _type = plan.type;
      _categoryId = category?.id;
      if (plan.accountId != null) _accountId = plan.accountId;
      _toAccountId = plan.toAccountId;
      _setAmountText(poishaToInput(plan.amount));
      _fee.text = plan.transferFee > 0 ? poishaToInput(plan.transferFee) : '';
      if (plan.transferFee > 0) _moreOpen = true;
      _note.text = _smsNote(sms);
      final day = sms.date;
      if (day != null && !day.isAfter(dateOnly(now))) _day = day;
      _smsSource = sms.source;
      _smsWalletIsTo = plan.walletIsTo;
      _error = null;
      _notice = [
        tr('Read from the SMS: {type} of {amount}.', {
          'type': typeName,
          'amount': formatPoisha(plan.amount),
        }),
        accountNote,
        ?balanceNote,
        tr('Check it and save.'),
      ].join(' ');
    });
    FocusScope.of(context).unfocus();
  }

  /// What is written in the note: what was done, with whom, and the id that
  /// tells this message from the next one.
  String _smsNote(SmsEntry sms) {
    final what = switch (sms.kind) {
      SmsKind.cashOut => tr('Cash out'),
      SmsKind.cashIn => tr('Cash in'),
      SmsKind.received => tr('Received'),
      SmsKind.sent => tr('Sent'),
      SmsKind.payment => tr('Payment'),
      SmsKind.recharge => tr('Mobile recharge'),
      SmsKind.bill => tr('Bill'),
      SmsKind.debited => tr('Debited'),
    };
    final withFee =
        sms.fee > 0 &&
            sms.kind != SmsKind.cashOut &&
            sms.kind != SmsKind.cashIn &&
            sms.kind != SmsKind.received
        ? tr('{fee} fee included', {'fee': formatPoisha(sms.fee)})
        : null;
    return [
      what,
      ?sms.counterparty,
      ?withFee,
      if (sms.trxId != null) 'TrxID ${sms.trxId}',
    ].join(' · ');
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _fee.dispose();
    _usd.dispose();
    _amountFocus.dispose();
    _noteFocus.dispose();
    _feeFocus.dispose();
    _usdFocus.dispose();
    super.dispose();
  }

  void _setAmountText(String text) {
    _amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _loadReceipt() async {
    final photo = await ref
        .read(transactionsRepositoryProvider)
        .receiptOf(widget.args.editId!);
    if (mounted && !_receiptChanged) setState(() => _receipt = photo);
  }

  void _setType(TransactionType type) {
    setState(() {
      _type = type;
      _error = null;
      _notice = null;
      // Categories differ between income and expense.
      _categoryId = null;
      _split = null;
    });
  }

  /// Switches between the keyboard and the calculator keypad. Leaving the
  /// calculator turns a sum into its result, so the field holds a plain number
  /// again.
  void _toggleCalculator() {
    if (_calculator) {
      final text = _amount.text;
      if (expressionHasOperator(text)) {
        final result = evaluateAmount(text);
        if (result == null) {
          setState(() => _error = tr('Check the calculation first.'));
          return;
        }
        _setAmountText(result > 0 ? poishaToInput(result) : '');
      }
      setState(() {
        _calculator = false;
        _error = null;
      });
      _amountFocus.requestFocus();
    } else {
      FocusScope.of(context).unfocus();
      setState(() {
        _calculator = true;
        _keypadOpen = true;
        _error = null;
      });
    }
  }

  void _openKeypad() {
    if (!_calculator || _keypadOpen) return;
    FocusScope.of(context).unfocus();
    setState(() => _keypadOpen = true);
  }

  void _closeKeypad() {
    if (_keypadOpen) setState(() => _keypadOpen = false);
  }

  /// Takes [id] as the category. A new entry then has its amount, so the
  /// keypad makes room for the rest of the form.
  void _setCategory(int id) {
    if (_isAdding) _amountFocus.unfocus();
    setState(() {
      _categoryId = id;
      _error = null;
      if (_isAdding) _keypadOpen = false;
    });
  }

  void _onKey(String key) {
    setState(() {
      _setAmountText(applyKey(_amount.text, key));
      _error = null;
      _notice = null;
    });
  }

  void _onAmountChanged(String _) => setState(() {
    _error = null;
    _notice = null;
  });

  /// The keyboard's "next": on to the category, which is what comes after
  /// the amount.
  void _onAmountSubmitted(String _) {
    _amountFocus.unfocus();
    if (_type != TransactionType.transfer && _categoryId == null) {
      _chooseCategory();
    }
  }

  Future<bool> _save() async {
    final amount = evaluateAmount(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = tr('Enter an amount.'));
      return false;
    }
    final accountId = _accountId;
    if (accountId == null) {
      setState(() => _error = tr('Choose an account.'));
      return false;
    }
    var fee = 0;
    if (_type == TransactionType.transfer &&
        !_isEditing &&
        _fee.text.trim().isNotEmpty) {
      final parsed = parseTakaToPoisha(_fee.text);
      if (parsed == null) {
        setState(() => _error = tr('Enter a valid fee, like 15 or 15.50.'));
        return false;
      }
      fee = parsed;
    }

    int? usd;
    if (_dollarAccount != null && _usd.text.trim().isNotEmpty) {
      usd = parseTakaToPoisha(_usd.text);
      if (usd == null || usd <= 0) {
        setState(
          () => _error = tr('Enter a valid dollar amount, like 25 or 25.50.'),
        );
        return false;
      }
    }

    final split = _type == TransactionType.expense ? _split : null;
    if (split != null && splitTotal(split) != amount) {
      setState(
        () => _error = tr(
          'The parts add up to {parts}, not {amount}. Tap the split to fix it.',
          {
            'parts': formatPoisha(splitTotal(split)),
            'amount': formatPoisha(amount),
          },
        ),
      );
      return false;
    }

    final isTransfer = _type == TransactionType.transfer;
    final picked = _time;
    final time = picked != null
        ? DateTime(2000, 1, 1, picked.hour, picked.minute)
        : _isEditing
        ? _data.source!.date
        : ref.read(clockProvider)();
    final input = TransactionInput(
      type: _type,
      amount: amount,
      accountId: accountId,
      toAccountId: isTransfer ? _toAccountId : null,
      categoryId: isTransfer ? null : _categoryId,
      date: combineDayWithTime(_day, time),
      note: _note.text,
      usdAmount: usd,
      tagId: isTransfer ? null : _tagId,
      feeling: _type == TransactionType.expense ? _feeling : null,
      receipt: _receiptChanged ? (bytes: _receipt) : null,
    );

    setState(() {
      _saving = true;
      _error = null;
    });
    final repository = ref.read(transactionsRepositoryProvider);
    try {
      if (split != null) {
        await repository.saveSplit(
          input,
          split,
          editId: _isEditing ? widget.args.editId : null,
        );
        if (!_isEditing) await _rememberSmsAccount();
      } else if (_isEditing) {
        await repository.updateTransaction(widget.args.editId!, input);
      } else {
        await repository.addTransaction(input, fee: fee);
        await _rememberSmsAccount();
      }
      if (mounted) showSaveTick(context);
      return true;
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _error = describeError(e);
          _saving = false;
        });
      }
      return false;
    }
  }

  /// After an entry made from an SMS is saved, remembers the account the
  /// person ended with for that kind of SMS, so the next one goes there.
  Future<void> _rememberSmsAccount() async {
    final source = _smsSource;
    final wallet = _smsWalletIsTo ? _toAccountId : _accountId;
    if (source == null || wallet == null) return;
    try {
      await rememberSmsAccount(ref.read(appDatabaseProvider), source, wallet);
    } on Object {
      // Remembering is a convenience; the entry is saved either way.
    }
  }

  /// Opens the "Add several" screen. When it saved something the single form
  /// has nothing left to do, so it closes too.
  Future<void> _addSeveral() async {
    final saved = await context.push<bool>(
      AppRoutes.addSeveral,
      extra: AddSeveralStart(
        draft: BatchDraft(
          type: _type,
          amountText: _amount.text,
          accountId: _accountId,
          toAccountId: _toAccountId,
          categoryId: _type == TransactionType.transfer ? null : _categoryId,
          note: _note.text,
        ),
        day: _day,
        time: _time,
        hasMore:
            _fee.text.trim().isNotEmpty ||
            _usd.text.trim().isNotEmpty ||
            _tagId != null ||
            _feeling != null ||
            _split != null ||
            _receipt != null,
        onSaved: _emptyAfterMove,
      ),
    );
    if (saved == true && mounted) context.pop(true);
  }

  /// What was on the form has been saved from Add several.
  void _emptyAfterMove() {
    if (!mounted) return;
    setState(() {
      _setAmountText('');
      _categoryId = null;
      _split = null;
      _receipt = null;
      _receiptChanged = false;
      _tagId = null;
      _feeling = null;
      _note.clear();
      _fee.clear();
      _usd.clear();
      _dollarsOpen = false;
      _forgetRate();
    });
  }

  /// The menu of an entry being edited: a copy of it, or delete it (the
  /// message has an Undo).
  Future<void> _onEntryMenu(String action) async {
    final id = widget.args.editId!;
    if (action == 'duplicate') {
      context.pushReplacement(AppRoutes.duplicateTransaction(id));
      return;
    }
    final deleted = await deleteTransactionWithUndo(context, ref, id);
    if (deleted && mounted) context.pop(true);
  }

  Future<void> _saveAndClose() async {
    // The screen that opened the form can tell it was saved (true).
    if (await _save() && mounted) context.pop(true);
  }

  /// Saves, then empties the form for the next one. The account, the type and
  /// the date stay, since the next one is usually alike (several things
  /// bought on the same day).
  Future<void> _saveAndAddAnother() async {
    final saved = _masked
        ? hiddenAmountText
        : formatPoisha(evaluateAmount(_amount.text) ?? 0);
    if (!await _save() || !mounted) return;
    setState(() {
      _setAmountText('');
      _masked = false;
      _categoryId = null;
      _split = null;
      _receipt = null;
      _receiptChanged = false;
      _saving = false;
      _smsSource = null;
      _notice = tr('Saved {amount}. Add the next one.', {'amount': saved});
      _note.clear();
      _fee.clear();
      _usd.clear();
      _dollarsOpen = false;
      _forgetRate();
      // The next one starts with its amount.
      _keypadOpen = _calculator;
    });
    if (!_calculator) _amountFocus.requestFocus();
  }

  Future<void> _pickDate() async {
    _closeKeypad();
    final today = dateOnly(ref.read(clockProvider)());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.isAfter(today) ? today : _day,
      firstDate: DateTime(2000),
      lastDate: today,
      currentDate: today,
    );
    if (picked != null && mounted) setState(() => _day = dateOnly(picked));
  }

  Future<void> _pickTime() async {
    _closeKeypad();
    final now = ref.read(clockProvider)();
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.fromDateTime(now),
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _addAccountFirst() async {
    await context.push(AppRoutes.newAccount);
    ref.invalidate(transactionFormDataProvider(widget.args));
  }

  Future<void> _addCategory() async {
    final id = await context.push<int>(AppRoutes.newCategory(type: _type.name));
    ref.invalidate(transactionFormDataProvider(widget.args));
    // The category that was just made is the one wanted.
    if (id != null && mounted) {
      setState(() {
        _categoryId = id;
        _error = null;
      });
    }
  }

  /// Makes the fee category the form offers and takes it.
  Future<void> _makeSuggestedCategory() async {
    final name = _suggestCategory;
    if (name == null) return;
    final id = await ref.read(categoriesRepositoryProvider).feeCategoryId(name);
    ref.invalidate(transactionFormDataProvider(widget.args));
    if (!mounted) return;
    setState(() {
      _categoryId = id;
      _suggestCategory = null;
      _error = null;
    });
  }

  /// Offers to make the fee category that is not there yet, while the
  /// category is still the one the form started with.
  Widget _categorySuggestion(BuildContext context) {
    final name = _suggestCategory;
    if (name == null ||
        _type != TransactionType.expense ||
        _categoryId != widget.startCategoryId) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Card.outlined(
        key: const ValueKey('category-suggestion'),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Icon(Icons.lightbulb_outline, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('There is no "{name}" category yet.', {'name': tr(name)}),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton(
                key: const ValueKey('make-suggested-category'),
                onPressed: _makeSuggestedCategory,
                child: Text(tr('Make it')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseCategory() async {
    _amountFocus.unfocus();
    _closeKeypad();
    final options = _data.options;
    final pick = await showCategoryPicker(
      context,
      title: _type == TransactionType.income
          ? tr('Income category')
          : tr('Expense category'),
      categories: options.categoriesFor(_type),
      frequentIds: options.frequentIdsFor(_type),
      selectedId: _categoryId,
    );
    if (!mounted) return;
    switch (pick) {
      case CategoryPicked(:final id):
        _setCategory(id);
      case CategoryAddRequested():
        await _addCategory();
      case CategoryTopLevelChosen() || null:
        break;
    }
  }

  /// Shares the expense over several categories on a page of its own. Without
  /// an amount on the form, the parts make it.
  Future<void> _openSplit() async {
    _amountFocus.unfocus();
    _closeKeypad();
    final amount = evaluateAmount(_amount.text);
    final options = _data.options;
    final parts = await showSplitExpense(
      context,
      total: amount == null || amount <= 0 ? null : amount,
      categories: options.categoriesFor(TransactionType.expense),
      frequentIds: options.frequentIdsFor(TransactionType.expense),
      parts: _split ?? const [],
      firstCategoryId: _categoryId,
      standingOf: _standingOf,
    );
    if (parts == null || !mounted) return;
    setState(() {
      _split = parts;
      _categoryId = parts.first.categoryId;
      _error = null;
      if (amount == null || amount <= 0) {
        _setAmountText(poishaToInput(splitTotal(parts)));
      }
    });
  }

  /// Under the category: shares the expense over several.
  Widget _splitButton(Set<AppFeature> on) {
    if (_type != TransactionType.expense ||
        _split != null ||
        // Its parts would count as real spending.
        (_isEditing && _data.source!.isAdjustment) ||
        !on.contains(AppFeature.splitEntry)) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      key: const ValueKey('split-open'),
      onPressed: _openSplit,
      icon: const Icon(Icons.call_split, size: 18),
      label: Text(tr('Split over categories')),
    );
  }

  /// Opens the account sheet and hands the chosen id to [onChosen].
  Future<void> _chooseAccount({
    required String title,
    required int? selected,
    required ValueChanged<int> onChosen,
    int? disabled,
  }) async {
    _amountFocus.unfocus();
    _closeKeypad();
    final id = await showAccountPicker(
      context,
      title: title,
      accounts: [
        for (final account in _data.options.accounts)
          if (!account.isArchived || account.id == selected) account,
      ],
      balances: _balances(),
      selectedId: selected,
      disabledId: disabled,
    );
    if (id == null || !mounted) return;
    setState(() {
      onChosen(id);
      _error = null;
    });
  }

  Map<int, int> _balances() => {
    for (final item
        in ref.read(accountsProvider(true)).value ??
            const <AccountWithBalance>[])
      item.account.id: item.balance,
  };

  Account? _account(int? id) {
    for (final account in _data.options.accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  /// The account the dollars are written for: the one an expense is spent
  /// from or an income refunded to, whatever its kind. A transfer takes
  /// dollars only into a credit card whose dollars a payment clears; an
  /// allowance is not refilled by paying.
  Account? get _dollarAccount {
    if (_type == TransactionType.transfer) {
      final to = _account(_toAccountId);
      return to != null && to.isCreditCard && !to.hasDollarAllowance
          ? to
          : null;
    }
    return _account(_accountId);
  }

  /// What the dollar allowance of the account would be after this entry, in
  /// cents, or null when the account has none, no dollars were typed, or the
  /// entry falls outside the period the allowance is counted in.
  int? get _allowanceAfter {
    final account = _dollarAccount;
    if (account == null || _type == TransactionType.transfer) return null;
    final allowance = ref.watch(dollarAllowancesProvider)[account.id];
    final usd = parseTakaToPoisha(_usd.text);
    if (allowance == null || usd == null || usd <= 0) return null;
    final period = allowance.period;
    if (period != null && !period.contains(_day)) return null;
    var left = allowance.left;
    // An entry being changed is already counted in what is used.
    final source = _data.source;
    if (_isEditing &&
        source != null &&
        source.accountId == account.id &&
        source.usdAmount != null &&
        (period == null || period.contains(dateOnly(source.date)))) {
      left += source.type == TransactionType.income
          ? -source.usdAmount!
          : source.usdAmount!;
    }
    return _type == TransactionType.income ? left + usd : left - usd;
  }

  /// The dollar box is shown: opened, or it already holds something.
  bool get _showDollars => _dollarsOpen || _usd.text.trim().isNotEmpty;

  /// Opens the dollar box and puts the cursor in it.
  void _openDollars() {
    setState(() => _dollarsOpen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _usdFocus.requestFocus();
    });
  }

  /// Folds the dollar box away and forgets what was in it.
  void _closeDollars() {
    setState(() {
      _usd.clear();
      _dollarsOpen = false;
      _forgetRate();
      _error = null;
    });
  }

  /// What the button that opens the dollar box says, by what is entered.
  String get _dollarAsk => switch (_type) {
    TransactionType.income => tr('Refunded in dollars?'),
    TransactionType.transfer => tr('Dollars this payment clears?'),
    TransactionType.expense => tr('Paid in dollars?'),
  };

  /// The label and hint of the dollar field, by what is being entered.
  ({String label, String? hint}) get _dollarTexts {
    final account = _dollarAccount;
    final creditLine =
        account != null && account.isCreditCard && !account.hasDollarAllowance;
    switch (_type) {
      case TransactionType.income:
        return (
          label: tr('Refunded in dollars (optional)'),
          hint: creditLine
              ? tr('Lowers the dollars you owe on the card.')
              : account != null && account.hasDollarAllowance
              ? tr('Gives the dollars back to the allowance.')
              : null,
        );
      case TransactionType.transfer:
        return (
          label: tr('Dollars this payment clears (optional)'),
          hint: tr('Lowers the dollars you owe on the card.'),
        );
      case TransactionType.expense:
        final amount = evaluateAmount(_amount.text);
        final usd = parseTakaToPoisha(_usd.text);
        final rate = amount == null || usd == null || usd <= 0
            ? null
            : amount / usd;
        return (
          label: tr('Spent in dollars (optional)'),
          hint: rate == null
              ? tr('The taka above stays what the bank charges.')
              : tr('About {rate} for each dollar.', {
                  'rate': localizeDigits('৳${rate.toStringAsFixed(2)}'),
                }),
        );
    }
  }

  /// What saving would do to the accounts, or null while the amount is empty.
  TransactionEffect? get _effect {
    final amount = evaluateAmount(_amount.text);
    final from = _accountId;
    if (amount == null || amount <= 0 || from == null) return null;
    final isTransfer = _type == TransactionType.transfer;
    return TransactionEffect(
      type: _type,
      amount: amount,
      accountId: from,
      toAccountId: isTransfer ? _toAccountId : null,
      fee: isTransfer && !_isEditing ? (parseTakaToPoisha(_fee.text) ?? 0) : 0,
    );
  }

  /// What the transaction being edited did to the balances, which the
  /// accounts already include.
  TransactionEffect? get _oldEffect {
    final source = _data.source;
    if (!_isEditing || source == null) return null;
    return TransactionEffect(
      type: source.type,
      amount: source.amount,
      accountId: source.accountId,
      toAccountId: source.toAccountId,
    );
  }

  /// What the chosen category holds this month, and what is left of its
  /// budget, with this entry added once an amount is typed. Nothing while no
  /// category is chosen or the numbers are not read yet.
  Widget _standingNote() {
    final id = _categoryId;
    // This month's income would give a covered amount away too.
    if (id == null || _masked || _type == TransactionType.transfer) {
      return const SizedBox.shrink();
    }
    return _standingOf(id, [
      (categoryId: id, amount: evaluateAmount(_amount.text) ?? 0),
    ]);
  }

  /// How the category [id] stands with [parts], the entry as it is written now.
  Widget _standingOf(int id, List<SplitPart> parts) {
    final source = _data.source;
    final savedIn = _isEditing && source?.type == _type
        ? source?.categoryId
        : null;
    return EntryStanding(
      categoryId: id,
      parts: parts,
      type: _type,
      day: _day,
      categories: _data.options.categoriesFor(_type),
      saved: savedIn == null
          ? null
          : (categoryId: savedIn, amount: source!.amount, date: source.date),
    );
  }

  /// The wallet card for [accountId]: its balance, and what the balance will
  /// be once this transaction is saved.
  Widget _accountCard({
    required Key key,
    required int? accountId,
    required String? caption,
    required String placeholder,
    required VoidCallback onTap,
    required Map<int, int> balances,
    bool stacked = false,
    bool slim = false,
  }) {
    final account = _account(accountId);
    if (account == null) {
      return _ChooseTile(
        key: key,
        icon: Icons.account_balance_wallet_outlined,
        label: placeholder,
        onTap: onTap,
      );
    }
    final balance = balances[account.id];
    final effect = _effect;
    return KeyedSubtree(
      key: key,
      child: AccountCard(
        compact: true,
        slim: slim,
        hideBalance: ref.watch(
          preferencesProvider.select((p) => p.hideBalances),
        ),
        stacked: stacked,
        account: account,
        caption: caption,
        balance: balance,
        // "After this" would give a covered amount away.
        balanceAfter: _masked || balance == null || effect == null
            ? null
            : projectedBalance(
                current: balance,
                account: account.id,
                after: effect,
                before: _oldEffect,
              ),
        trailing: const Icon(Icons.unfold_more, color: Colors.white70),
        onTap: onTap,
      ),
    );
  }

  /// What the text fields held on opening, to tell if anything was typed.
  late final _snapshot = TextSnapshot([_amount, _note, _fee, _usd]);

  /// The day the form last saw.
  late DateTime _today = ref.read(todayProvider);

  @override
  Widget build(BuildContext context) {
    _followDay(ref.watch(todayProvider));
    return DiscardGuard(
      snapshot: _snapshot,
      alsoChanged: _receiptChanged || _split != null || _broughtBack,
      child: _buildForm(context),
    );
  }

  /// A new entry with nothing written takes the new day. One that is half
  /// written keeps its date, which the day chips then name rightly.
  void _followDay(DateTime today) {
    if (today == _today) return;
    final blank = _amount.text.isEmpty && _note.text.isEmpty;
    if (!_isEditing && blank && _day == _today) _day = today;
    _today = today;
  }

  Widget _buildForm(BuildContext context) {
    final on = ref.watch(featuresProvider);
    final options = _data.options;
    final title = Text(
      _isEditing ? tr('Edit transaction') : tr('Add transaction'),
    );

    if (options.accounts.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: title),
        body: EmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: tr('Add an account first'),
          message: tr('Pick an account, like Cash or bKash.'),
          action: FilledButton(
            onPressed: _addAccountFirst,
            child: Text(tr('Add account')),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final colors = context.financeColors;
    final textFieldFocused =
        _noteFocus.hasFocus || _feeFocus.hasFocus || _usdFocus.hasFocus;
    final amountColor = switch (_type) {
      TransactionType.income => colors.income,
      TransactionType.expense => colors.expense,
      TransactionType.transfer => theme.colorScheme.onSurface,
    };
    // The balances come from their own stream. Watching it keeps the numbers
    // right while the form is open (they change after "Save & new").
    ref.watch(accountsProvider(true));
    final balances = _balances();

    // Under the amount where there is room, so the keypad never covers which
    // wallet it is. On a small phone, or with big letters, it stays below the
    // categories, which would be pushed behind the keypad otherwise.
    final accountOnTop =
        MediaQuery.sizeOf(context).height >=
        700 * MediaQuery.textScalerOf(context).scale(1);
    final account = _type == TransactionType.transfer
        ? null
        : _accountCard(
            key: const ValueKey('account-field'),
            accountId: _accountId,
            caption: null,
            placeholder: tr('Choose account'),
            balances: balances,
            slim: accountOnTop,
            onTap: () => _chooseAccount(
              title: tr('Account'),
              selected: _accountId,
              onChosen: (id) => _accountId = id,
            ),
          );

    final header = <Widget>[
      if (_isAdding && widget.payCardId == null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: _lineOpen
              ? QuickTypeBar(
                  options: options,
                  onApply: (entry) {
                    _lineOpen = false;
                    _applyQuick(entry);
                  },
                  today: dateOnly(ref.read(clockProvider)()),
                )
              : _otherWays(on),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: SegmentedButton<TransactionType>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: TransactionType.expense,
              label: _oneLine(tr('Expense')),
            ),
            ButtonSegment(
              value: TransactionType.income,
              label: _oneLine(tr('Income')),
            ),
            ButtonSegment(
              value: TransactionType.transfer,
              label: _oneLine(tr('Transfer')),
            ),
          ],
          selected: {_type},
          onSelectionChanged: (selection) => _setType(selection.first),
        ),
      ),
      if (_masked)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: MaskedAmount(onShow: () => setState(() => _masked = false)),
        )
      else
        _AmountInput(
          controller: _amount,
          focusNode: _amountFocus,
          color: amountColor,
          calculator: _calculator,
          autofocus: _isAdding && !_calculator,
          keypadClosed: _calculator && !_keypadOpen,
          keypadHere: _calculator && _keypadOpen && !textFieldFocused,
          onTap: _openKeypad,
          onToggleCalculator: _toggleCalculator,
          onChanged: _onAmountChanged,
          onSubmitted: _onAmountSubmitted,
        ),
      if (accountOnTop && account != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: account,
        ),
      if (_notice != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _notice!,
                  key: const ValueKey('form-notice'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];

    final dollars =
        _dollarAccount != null && !_masked && on.contains(AppFeature.dollars);
    final fields = <Widget>[
      if (_type == TransactionType.transfer)
        ..._transferFields(context, balances)
      else ...[
        _moneyPath(amountColor, joined: accountOnTop && account != null),
        _categoryArea(context),
        _categorySuggestion(context),
        if (!accountOnTop && account != null) ...[
          const SizedBox(height: 12),
          account,
        ],
      ],
      // What only some entries need, side by side.
      Wrap(
        spacing: 8,
        children: [
          _splitButton(on),
          if (dollars && !_showDollars)
            TextButton.icon(
              key: const ValueKey('usd-add'),
              onPressed: _openDollars,
              icon: const Icon(Icons.attach_money, size: 18),
              label: Text(_dollarAsk),
            ),
        ],
      ),
      if (dollars) ...[
        if (_showDollars) ...[
          const SizedBox(height: 16),
          MoneyFormField(
            key: const ValueKey('usd-field'),
            controller: _usd,
            focusNode: _usdFocus,
            label: _dollarTexts.label,
            prefix: '\$ ',
            isRequired: false,
            onChanged: (_) => setState(() {
              _error = null;
              _notice = null;
              _followDollars();
            }),
            helperText: _dollarTexts.hint,
            suffixIcon: IconButton(
              key: const ValueKey('usd-close'),
              tooltip: tr('Remove the dollars'),
              icon: const Icon(Icons.close),
              onPressed: _closeDollars,
            ),
          ),
          if (_type == TransactionType.expense)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('usd-rate'),
                onPressed: _fetchingRate ? null : _useTodaysRate,
                icon: _fetchingRate
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_download_outlined, size: 18),
                label: Text(tr('Use today\'s rate')),
              ),
            ),
          if (_rateNote != null && _type == TransactionType.expense) ...[
            Text(
              _rateNote!,
              key: const ValueKey('usd-rate-note'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const RateCredit(),
          ],
          if (_allowanceAfter case final after?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                after < 0
                    ? tr('Over the dollar allowance by {amount}', {
                        'amount': formatUsd(-after),
                      })
                    : tr('Dollars left after this: {amount}', {
                        'amount': formatUsd(after),
                      }),
                key: const ValueKey('usd-allowance-after'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: after < 0
                      ? context.financeColors.expense
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ],
      const SizedBox(height: 16),
      _SectionLabel(tr('Date')),
      _dateChips(context),
      const SizedBox(height: 16),
      TextField(
        key: const ValueKey('note-field'),
        controller: _note,
        focusNode: _noteFocus,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: tr('Note')),
      ),
      _noteSuggestions(context),
      // A transfer only has a fee to add, and only when it is new.
      if (_type != TransactionType.transfer ||
          (!_isEditing && _data.options.accounts.length >= 2))
        _moreDetails(context, on),
    ];

    final keypad = _calculator && _keypadOpen && !textFieldFocused
        ? AmountKeypad(onKey: _onKey)
        : null;

    // The path from the account card starts at the card itself.
    final fieldsTop = accountOnTop && account != null ? 0.0 : 8.0;
    final saveBar = _saveBar(theme);

    // The calculator keypad and the Save buttons take about 300 dp. On a
    // short window (a phone turned sideways, split screen) nothing is left
    // for the fields, so everything scrolls together. The window height does
    // not shrink when the system keyboard opens, so typing keeps the normal
    // layout with the Save buttons above the keyboard.
    final isShort = MediaQuery.sizeOf(context).height < 520;

    return Scaffold(
      appBar: AppBar(
        title: title,
        actions: [
          const HelpButton('transactions'),
          if (_isEditing)
            PopupMenuButton<String>(
              key: const ValueKey('entry-menu'),
              onSelected: _onEntryMenu,
              itemBuilder: (context) => [
                PopupMenuItem(
                  key: const ValueKey('entry-menu-duplicate'),
                  value: 'duplicate',
                  child: Text(tr('Duplicate')),
                ),
                PopupMenuItem(
                  key: const ValueKey('entry-menu-delete'),
                  value: 'delete',
                  child: Text(tr('Delete')),
                ),
              ],
            ),
        ],
      ),
      body: isShort
          ? ListView(
              children: [
                ...header,
                Padding(
                  padding: EdgeInsets.fromLTRB(16, fieldsTop, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: fields,
                  ),
                ),
                ?keypad,
                saveBar,
              ],
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: 8),
                    children: [
                      ...header,
                      Padding(
                        padding: EdgeInsets.fromLTRB(16, fieldsTop, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: fields,
                        ),
                      ),
                    ],
                  ),
                ),
                ?keypad,
                saveBar,
              ],
            ),
    );
  }

  List<Widget> _transferFields(BuildContext context, Map<int, int> balances) {
    final accounts = _data.options.accounts;
    if (accounts.length < 2) {
      return [
        EmptyState(
          icon: Icons.swap_horiz,
          title: tr('You need two accounts'),
          message: tr('Move money from one account to another.'),
          action: FilledButton(
            onPressed: _addAccountFirst,
            child: Text(tr('Add account')),
          ),
        ),
      ];
    }
    final canSwap = _accountId != null && _toAccountId != null;
    // One above the other, each as wide as the screen, so the name and the
    // balance have room. The swap button has a row of its own between them:
    // it never covers a card.
    return [
      _accountCard(
        key: const ValueKey('from-field'),
        accountId: _accountId,
        caption: tr('From'),
        placeholder: tr('From'),
        balances: balances,
        onTap: () => _chooseAccount(
          title: tr('Move money from'),
          selected: _accountId,
          disabled: _toAccountId,
          onChosen: (id) => _accountId = id,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            const Expanded(child: Divider()),
            IconButton.filledTonal(
              key: const ValueKey('swap-accounts'),
              tooltip: tr('Swap From and To'),
              icon: const Icon(Icons.swap_vert),
              onPressed: canSwap
                  ? () => setState(() {
                      final from = _accountId;
                      _accountId = _toAccountId;
                      _toAccountId = from;
                    })
                  : null,
            ),
            const Expanded(child: Divider()),
          ],
        ),
      ),
      _accountCard(
        key: const ValueKey('to-field'),
        accountId: _toAccountId,
        caption: tr('To'),
        placeholder: tr('To'),
        balances: balances,
        onTap: () => _chooseAccount(
          title: tr('Move money to'),
          selected: _toAccountId,
          disabled: _accountId,
          onChosen: (id) => _toAccountId = id,
        ),
      ),
    ];
  }

  /// The categories to choose with one tap: the ones used often, and after them
  /// the first groups of the list, so a new person has a grid too. The app's
  /// own ones for loans and corrections are never picked by hand.
  List<Category> _quickCategories() {
    const notByHand = {
      balanceAdjustmentCategoryName,
      loanCategoryName,
      investmentCategoryName,
      investmentProfitCategoryName,
    };
    final usable = [
      for (final c in _data.options.categoriesFor(_type))
        if (!c.isArchived && !notByHand.contains(c.name)) c,
    ];
    final byId = {for (final c in usable) c.id: c};
    final often = [
      for (final id in _data.options.frequentIdsFor(_type)) ?byId[id],
    ];
    final groups = [
      for (final c in usable)
        if (c.parentId == null && !often.contains(c)) c,
    ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return [...often, ...groups].take(7).toList();
  }

  /// The way the money goes between the account and the category, in words.
  Widget _moneyPath(Color color, {required bool joined}) {
    final income = _type == TransactionType.income;
    final asking = _categoryId == null && _split == null;
    return MoneyPath(
      key: const ValueKey('money-path'),
      text: asking
          ? (income ? tr('Where did it come from?') : tr('What was it for?'))
          : (income ? tr('Came from') : tr('Spent on')),
      up: income,
      color: color,
      moving: _step != EntryStep.amount,
      asking: asking,
      joined: joined,
    );
  }

  /// Other ways to fill the form, each with its name.
  Widget _otherWays(Set<AppFeature> on) {
    Widget way(String key, IconData icon, String label, VoidCallback onTap) =>
        ActionChip(
          key: ValueKey(key),
          avatar: Icon(icon, size: 18),
          label: Text(label),
          onPressed: onTap,
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          way('quick-type-open', Icons.bolt, tr('One line'), () {
            _amountFocus.unfocus();
            setState(() {
              _keypadOpen = false;
              _lineOpen = true;
            });
          }),
          if (on.contains(AppFeature.smsPaste))
            way('paste-sms', Icons.sms_outlined, tr('SMS'), _pasteSms),
          if (widget.prefillAmount == null &&
              on.contains(AppFeature.addSeveral))
            way(
              'add-several',
              Icons.playlist_add,
              tr('Add several'),
              _addSeveral,
            ),
        ],
      ),
    );
  }

  /// A word that gets smaller instead of breaking in two with big letters.
  static Widget _oneLine(String text) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));

  EntryStep get _step => nextEntryStep(
    type: _type,
    amount: evaluateAmount(_amount.text),
    accountId: _accountId,
    toAccountId: _toAccountId,
    categoryId: _categoryId,
    isSplit: _type == TransactionType.expense && _split != null,
  );

  /// Takes the person to what is still missing.
  void _goTo(EntryStep step) {
    switch (step) {
      case EntryStep.amount:
        // Where the keys already are, only words can say what is missing.
        final waiting = _calculator ? _keypadOpen : _amountFocus.hasFocus;
        if (waiting) {
          setState(() => _error = tr('Enter an amount.'));
        } else if (_calculator) {
          _openKeypad();
        } else {
          _amountFocus.requestFocus();
        }
      case EntryStep.account:
        _chooseAccount(
          title: tr('Account'),
          selected: _accountId,
          onChosen: (id) => _accountId = id,
        );
      case EntryStep.toAccount:
        if (_data.options.accounts.length < 2) {
          _addAccountFirst();
          return;
        }
        _chooseAccount(
          title: tr('Move money to'),
          selected: _toAccountId,
          disabled: _accountId,
          onChosen: (id) => _toAccountId = id,
        );
      case EntryStep.category:
        _chooseCategory();
      case EntryStep.ready:
        break;
    }
  }

  /// The whole entry in one plain sentence, to read before saving.
  String? _sentence() {
    if (_masked || _step != EntryStep.ready) return null;
    final names = {
      for (final account in _data.options.accounts) account.id: account.name,
    };
    final args = {
      'amount': formatPoisha(evaluateAmount(_amount.text) ?? 0),
      'account': names[_accountId] ?? '',
    };
    if (_type == TransactionType.transfer) {
      return tr('{amount} from {account} to {to}', {
        ...args,
        'to': names[_toAccountId] ?? '',
      });
    }
    final split = _split;
    if (_type == TransactionType.expense && split != null) {
      return tr('{amount} from {account}, in {n} parts', {
        ...args,
        'n': split.length,
      });
    }
    args['category'] =
        _data.options
            .categoriesFor(_type)
            .where((c) => c.id == _categoryId)
            .firstOrNull
            ?.label ??
        '';
    return _type == TransactionType.income
        ? tr('{amount} into {account}, from {category}', args)
        : tr('{amount} from {account}, for {category}', args);
  }

  /// The bottom of the form: what went wrong or what will be saved, and the
  /// buttons. While something is missing there is one button, which names it
  /// and goes there.
  Widget _saveBar(ThemeData theme) {
    final step = _step;
    final error = _error;
    final sentence = _sentence();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  error,
                  key: const ValueKey('form-error'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              )
            else if (sentence != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  sentence,
                  key: const ValueKey('entry-sentence'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.tabular.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (step != EntryStep.ready)
              FilledButton.icon(
                key: const ValueKey('entry-next'),
                // Quiet while the amount is still to be typed.
                style: step == EntryStep.amount
                    ? FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        foregroundColor: theme.colorScheme.onSecondaryContainer,
                      )
                    : null,
                onPressed: _saving ? null : () => _goTo(step),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward, size: 18),
                label: Text(switch (step) {
                  EntryStep.amount => tr('Write the amount'),
                  EntryStep.account => tr('Choose account'),
                  EntryStep.toAccount => tr('Choose where it goes'),
                  EntryStep.category ||
                  EntryStep.ready => tr('Choose a category'),
                }),
              )
            else if (_isEditing)
              FilledButton(
                onPressed: _saving ? null : _saveAndClose,
                child: Text(tr('Save changes')),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('save-and-new'),
                      onPressed: _saving ? null : _saveAndAddAnother,
                      child: Text(tr('Save & new')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _saveAndClose,
                      child: Text(tr('Save')),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// The category: while none is chosen a grid of a few (and "All"), one tap
  /// each; then the tile with the chosen one.
  Widget _categoryArea(BuildContext context) {
    final options = _data.options;
    if (_split case final split?) {
      return SplitSummary(
        parts: split,
        categories: options.categoriesFor(TransactionType.expense),
        onTap: _openSplit,
        standingOf: _standingOf,
        onClear: () => setState(() => _split = null),
      );
    }
    if (_categoryId != null) return _categoryTile(context);

    final shown = _quickCategories();
    if (shown.isEmpty) return _categoryTile(context);

    final theme = Theme.of(context);
    Widget tile({
      required Key key,
      required Widget avatar,
      required String label,
      required VoidCallback onTap,
      bool dashed = false,
    }) => Material(
      color: dashed
          ? Colors.transparent
          : theme.colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: Corners.small,
        side: dashed
            ? BorderSide(color: theme.colorScheme.outline)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              avatar,
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );

    // Room for two lines of a name, also with big letters.
    final tileHeight = 44 + MediaQuery.textScalerOf(context).scale(32);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView(
          key: const ValueKey('quick-categories'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisExtent: tileHeight,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          children: [
            for (final category in shown)
              tile(
                key: ValueKey('quick-category-${category.id}'),
                avatar: CategoryAvatar(
                  icon: category.icon,
                  color: category.color,
                  radius: 16,
                ),
                label: category.label,
                onTap: () => _setCategory(category.id),
              ),
            tile(
              key: const ValueKey('category-field'),
              dashed: true,
              avatar: CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                child: Icon(
                  Icons.more_horiz,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              label: tr('All'),
              onTap: _chooseCategory,
            ),
          ],
        ),
      ],
    );
  }

  /// The trip or event, the feeling and the receipt, folded away: most
  /// entries have none.
  Widget _moreDetails(BuildContext context, Set<AppFeature> on) {
    final trips = on.contains(AppFeature.trips);
    final feelings = on.contains(AppFeature.feelings);
    final receipts = on.contains(AppFeature.receipts);
    // Nothing to fold away: an income or an expense with neither a trip nor a
    // feeling to give.
    if (_type != TransactionType.transfer &&
        !trips &&
        !receipts &&
        _receipt == null &&
        !(feelings && _type == TransactionType.expense)) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          key: const ValueKey('more-details'),
          onPressed: () => setState(() => _moreOpen = !_moreOpen),
          icon: Icon(_moreOpen ? Icons.expand_less : Icons.expand_more),
          iconAlignment: IconAlignment.end,
          label: Text(_moreOpen ? tr('Fewer details') : tr('More details')),
        ),
        if (_moreOpen)
          if (_type == TransactionType.transfer)
            MoneyFormField(
              controller: _fee,
              focusNode: _feeFocus,
              label: tr('Fee (optional)'),
              isRequired: false,
              onChanged: (_) => setState(() {}),
              helperText: tr('Saved as an expense on the "From" account.'),
            )
          else ...[
            if (trips) _tagSection(context),
            if (feelings && _type == TransactionType.expense) ...[
              if (trips) const SizedBox(height: 16),
              _feelingSection(),
            ],
          ],
        // One that is there can be seen also when the feature is off.
        if (_moreOpen && (receipts || _receipt != null))
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: ReceiptField(
              bytes: _receipt,
              draft: _draft,
              onChanged: (bytes) => setState(() {
                _receipt = bytes;
                _receiptChanged = true;
              }),
            ),
          ),
      ],
    );
  }

  /// Three chips for how an expense felt. Tapping the one chosen clears it.
  Widget _feelingSection() {
    Widget chip(Feeling feeling, IconData icon, String label) => ChoiceChip(
      key: ValueKey('feeling-${feeling.name}'),
      avatar: Icon(icon, size: 18),
      label: Text(label),
      selected: _feeling == feeling,
      showCheckmark: false,
      onSelected: (on) => setState(() => _feeling = on ? feeling : null),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(tr('How did it feel? (optional)')),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            chip(Feeling.need, Icons.check_circle_outline, tr('Needed')),
            chip(Feeling.want, Icons.favorite_border, tr('Wanted')),
            chip(
              Feeling.regret,
              Icons.sentiment_dissatisfied_outlined,
              tr('Regret'),
            ),
          ],
        ),
      ],
    );
  }

  /// How many tags are shown as chips before the rest are left out. The one
  /// chosen is always shown.
  static const _shownTags = 8;

  /// Chips for the trips and events, to tag an income or expense with one.
  Widget _tagSection(BuildContext context) {
    final all = ref.watch(tagsProvider).value ?? const <Tag>[];
    final shown = [
      for (final tag in all.take(_shownTags)) tag,
      for (final tag in all.skip(_shownTags))
        if (tag.id == _tagId) tag,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(tr('Trip or event (optional)')),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final tag in shown)
              FilterChip(
                key: ValueKey('tag-${tag.id}'),
                label: Text(tag.name),
                selected: _tagId == tag.id,
                onSelected: (on) => setState(() => _tagId = on ? tag.id : null),
              ),
            ActionChip(
              key: const ValueKey('new-tag'),
              avatar: const Icon(Icons.add, size: 18),
              label: Text(tr('New trip or event')),
              onPressed: _newTag,
            ),
          ],
        ),
      ],
    );
  }

  /// Looks up today's market rate for a dollar. With the taka amount still
  /// empty it fills it in from the dollars; the bank's own rate is what is
  /// charged, so the figure is only a start.
  /// Writes the taka of the dollars now typed, at the rate of this entry,
  /// unless the taka was typed by hand.
  void _followDollars() {
    final rate = _rate;
    if (rate == null || _type != TransactionType.expense) return;
    final taka = _amount.text.trim();
    if (taka.isNotEmpty && taka != _ratedAmount) return;
    final usd = _usd.text.trim().isEmpty ? 0 : parseTakaToPoisha(_usd.text);
    // A half typed number, such as "2.", changes nothing.
    if (usd != null) _fillTaka(usd, rate);
  }

  void _fillTaka(int usd, double rate) {
    final text = usd <= 0 ? '' : poishaToInput((usd * rate).round());
    _ratedAmount = text;
    _setAmountText(text);
  }

  void _forgetRate() {
    _rate = null;
    _ratedAmount = null;
    _rateNote = null;
  }

  Future<void> _useTodaysRate() async {
    final usd = parseTakaToPoisha(_usd.text);
    if (usd == null || usd <= 0) {
      setState(() => _error = tr('Enter the dollar amount first.'));
      return;
    }
    setState(() {
      _fetchingRate = true;
      _error = null;
    });
    try {
      final rate = await ref.read(rateServiceProvider).usdToBdt();
      if (!mounted) return;
      setState(() {
        _rate = rate;
        // The dollars may have been typed on while the rate was fetched.
        final dollars = parseTakaToPoisha(_usd.text) ?? usd;
        final taka = _amount.text.trim();
        // A saved taka belongs to its saved dollars: with others it is old.
        final outOfDate = taka == _savedTaka && dollars != _savedUsd;
        if (taka.isEmpty || taka == _ratedAmount || outOfDate) {
          _fillTaka(dollars, rate);
        }
        _rateNote = tr(
          'The market rate today is about {rate} for each dollar. Your '
          'bank\'s rate may differ.',
          {'rate': localizeDigits('৳${rate.toStringAsFixed(2)}')},
        );
      });
    } on RateException catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _fetchingRate = false);
    }
  }

  Future<void> _newTag() async {
    int? madeId;
    final saved = await showTagNameDialog(
      context,
      title: tr('New trip or event'),
      onSave: (name) async {
        madeId = await ref.read(tagsRepositoryProvider).createTag(name);
      },
    );
    if (saved == true && madeId != null && mounted) {
      setState(() => _tagId = madeId);
    }
  }

  Widget _categoryTile(BuildContext context) {
    final theme = Theme.of(context);
    final categories = _data.options.categoriesFor(_type);
    final byId = {for (final c in categories) c.id: c};
    final Category? selected = byId[_categoryId];
    // On a small phone with big letters the pill would leave no room for the
    // name; the line below says the same.
    final media = MediaQuery.of(context);
    final tight = media.size.width / media.textScaler.scale(1) < 260;
    final scheme = theme.colorScheme;

    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('category-field'),
        onTap: _chooseCategory,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  if (selected != null)
                    CategoryAvatar(icon: selected.icon, color: selected.color)
                  else
                    CircleAvatar(
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      child: Icon(
                        Icons.category_outlined,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selected == null
                              ? tr('Choose a category')
                              : selected.isArchived
                              ? tr('{name} (archived)', {
                                  'name': categoryPathLabel(selected, byId),
                                })
                              : categoryPathLabel(selected, byId),
                          key: const ValueKey('category-value'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: selected == null
                                ? theme.colorScheme.onSurfaceVariant
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (selected != null) ...[
                    if (!tight && !_masked)
                      ChangePill(
                        change: evaluateAmount(_amount.text) ?? 0,
                        color: scheme.onPrimaryContainer,
                        ground: scheme.primaryContainer,
                        textKey: const ValueKey('standing-change'),
                      ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.unfold_more,
                      color: scheme.onSurfaceVariant,
                      semanticLabel: tr('Change'),
                    ),
                  ] else
                    Icon(
                      Icons.search,
                      color: theme.colorScheme.onSurfaceVariant,
                      semanticLabel: tr('Search categories'),
                    ),
                ],
              ),
              _standingNote(),
            ],
          ),
        ),
      ),
    );
  }

  /// Notes written before, to tap instead of typing them again. Tapping one
  /// also fills the category and the amount of that earlier entry, but only
  /// where the form has none yet.
  Widget _noteSuggestions(BuildContext context) {
    if (_type == TransactionType.transfer || !_noteFocus.hasFocus) {
      return const SizedBox.shrink();
    }
    final past = ref.watch(pastNotesProvider).value;
    if (past == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: _note,
      builder: (context, _) {
        final suggestions = suggestNotes(past, _note.text, type: _type);
        if (suggestions.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            key: const ValueKey('note-suggestions'),
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (index, suggestion) in suggestions.indexed)
                ActionChip(
                  key: ValueKey('note-suggestion-$index'),
                  label: Text(suggestion.note),
                  onPressed: () => _useNote(suggestion),
                ),
            ],
          ),
        );
      },
    );
  }

  void _useNote(PastNote past) {
    setState(() {
      _note.text = past.note;
      _note.selection = TextSelection.collapsed(offset: past.note.length);
      final category = past.categoryId;
      final usable =
          category != null &&
          _data.options
              .categoriesFor(_type)
              .any((c) => c.id == category && !c.isArchived);
      if (_categoryId == null && usable) _categoryId = category;
      if (_amount.text.trim().isEmpty) {
        _setAmountText(poishaToInput(past.amount));
      }
    });
  }

  Widget _dateChips(BuildContext context) {
    final today = dateOnly(ref.read(clockProvider)());
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final isOther = !isSameDay(_day, today) && !isSameDay(_day, yesterday);

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        ChoiceChip(
          key: const ValueKey('date-today'),
          showCheckmark: false,
          label: Text(tr('Today')),
          selected: isSameDay(_day, today),
          onSelected: (_) => setState(() => _day = today),
        ),
        ChoiceChip(
          key: const ValueKey('date-yesterday'),
          showCheckmark: false,
          label: Text(tr('Yesterday')),
          selected: isSameDay(_day, yesterday),
          onSelected: (_) => setState(() => _day = yesterday),
        ),
        ChoiceChip(
          key: const ValueKey('date-other'),
          showCheckmark: false,
          avatar: const Icon(Icons.calendar_today, size: 16),
          label: Text(
            isOther
                ? DateFormat(_day.year == today.year ? 'd MMM' : 'd MMM yyyy')
                      .format(_day)
                : tr('Pick date'),
          ),
          selected: isOther,
          onSelected: (_) => _pickDate(),
        ),
        ChoiceChip(
          key: const ValueKey('date-time'),
          showCheckmark: false,
          avatar: const Icon(Icons.schedule, size: 16),
          tooltip: tr('Change the time'),
          label: Text(
            _time == null
                ? tr('Now')
                : formatClockTime(
                    DateTime(2000, 1, 1, _time!.hour, _time!.minute),
                  ),
          ),
          selected: _time != null,
          onSelected: (_) => _pickTime(),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}

/// A tile for something not chosen yet, which opens its chooser.
class _ChooseTile extends StatelessWidget {
  const _ChooseTile({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Align(
        alignment: Alignment.centerLeft,
        child: Text(label, overflow: TextOverflow.ellipsis),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(64),
        alignment: Alignment.centerLeft,
        shape: RoundedRectangleBorder(borderRadius: Corners.card),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
    );
  }
}

/// The amount: a big field typed on the keyboard, with a button beside it
/// that switches to the calculator keypad. With the calculator the field only
/// shows what the keypad builds, and the result of a sum is shown below it.
class _AmountInput extends StatelessWidget {
  const _AmountInput({
    required this.controller,
    required this.focusNode,
    required this.color,
    required this.calculator,
    required this.keypadClosed,
    required this.keypadHere,
    required this.onTap,
    required this.autofocus,
    required this.onToggleCalculator,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final Color color;
  final bool calculator;

  /// The calculator is on but its keypad is put away: show how to bring it
  /// back.
  final bool keypadClosed;

  /// The keypad is on screen and types here.
  final bool keypadHere;

  /// A tap on the amount, which opens the keypad again.
  final VoidCallback onTap;
  final bool autofocus;
  final VoidCallback onToggleCalculator;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  static final _operator = RegExp(r'[+\-×÷]');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.headlineLarge?.tabular.copyWith(
      color: color,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          // A ring says that this is where the keys type.
          ListenableBuilder(
            listenable: focusNode,
            builder: (context, child) => Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh,
                borderRadius: Corners.card,
                border: Border.all(
                  width: 2,
                  color: keypadHere || (!calculator && focusNode.hasFocus)
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                ),
              ),
              padding: const EdgeInsets.only(left: 14, right: 2),
              child: child,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('amount-field'),
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: autofocus,
                    readOnly: calculator,
                    showCursor: !calculator,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: calculator
                        ? null
                        : [AmountTextFormatter()],
                    textInputAction: TextInputAction.done,
                    onTap: onTap,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    style: style,
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: style?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      prefixText: '৳ ',
                      prefixStyle: style,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                if (keypadClosed)
                  IconButton(
                    key: const ValueKey('amount-edit'),
                    tooltip: tr('Edit'),
                    onPressed: onTap,
                    icon: const Icon(Icons.dialpad),
                  ),
                IconButton(
                  key: const ValueKey('calculator-toggle'),
                  tooltip: calculator
                      ? tr('Type with the keyboard')
                      : tr('Use the calculator'),
                  isSelected: calculator,
                  icon: const Icon(Icons.calculate_outlined),
                  selectedIcon: const Icon(Icons.keyboard_alt_outlined),
                  onPressed: onToggleCalculator,
                ),
              ],
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final result = evaluateAmount(value.text);
              if (!_operator.hasMatch(value.text) || result == null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '= ${formatPoisha(result)}',
                  key: const ValueKey('amount-result'),
                  style: theme.textTheme.titleMedium?.tabular.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
