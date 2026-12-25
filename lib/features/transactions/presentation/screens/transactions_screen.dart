import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/date_labels.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/month_switcher.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/core/widgets/range_banner.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/core/widgets/wide_columns.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/categories/presentation/widgets/category_picker_sheet.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/transactions/domain/day_groups.dart';
import 'package:hishab/features/transactions/domain/transaction_filter.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_stats.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/providers/transactions_providers.dart';
import 'package:hishab/features/transactions/presentation/widgets/account_choice_sheet.dart';
import 'package:hishab/features/transactions/presentation/widgets/filter_chips.dart';
import 'package:hishab/features/transactions/presentation/widgets/transaction_filter_sheet.dart';
import 'package:hishab/features/transactions/presentation/widgets/transaction_overview.dart';
import 'package:hishab/features/transactions/presentation/widgets/transaction_tile.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({
    this.initialFilter,
    this.title,
    this.startSelecting = false,
    super.key,
  });

  /// Opens with the ticks on, to choose several entries at once.
  final bool startSelecting;

  /// The filter the list starts with, when it is opened from a report.
  final TransactionFilter? initialFilter;

  /// The title, when it is not simply "Transactions".
  final String? title;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  late DateTime _month = monthStart(ref.read(clockProvider)());

  /// The day the screen last saw, to move on with the calendar.
  late DateTime _today = ref.read(todayProvider);
  late TransactionFilter _filter =
      widget.initialFilter ?? const TransactionFilter();
  bool _searching = false;
  final _search = TextEditingController();

  /// Deleted rows stay hidden here until the database stream catches up. A
  /// swiped `Dismissible` must leave the tree in the same frame.
  final _hiddenIds = <int>{};

  /// Several rows are being chosen, to change or delete them together.
  late bool _selecting = widget.startSelecting;
  final _selected = <int>{};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      if (_searching) {
        _search.clear();
        _filter = _filter.withQuery('');
      }
      _searching = !_searching;
    });
  }

  Future<void> _openFilterSheet() async {
    final result = await showModalBottomSheet<TransactionFilter>(
      context: context,
      // On the root navigator the sheet covers the bottom bar and the "Add"
      // button instead of opening underneath them.
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (context) => TransactionFilterSheet(initial: _filter),
    );
    if (result != null && mounted) setState(() => _filter = result);
  }

  void _clearFilters() {
    _search.clear();
    setState(() => _filter = const TransactionFilter());
  }

  void _startSelecting([int? first]) => setState(() {
    _selecting = true;
    _selected
      ..clear()
      ..addAll([?first]);
  });

  void _stopSelecting() => setState(() {
    _selecting = false;
    _selected.clear();
  });

  void _toggle(int id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  Future<void> _bulkDelete(List<TransactionItem> items) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          items.length == 1
              ? tr('Delete 1 transaction?')
              : tr('Delete {n} transactions?', {'n': items.length}),
        ),
        content: Text(
          tr(
            'Account balances follow at once. For a few seconds you can '
            'undo it.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            key: const ValueKey('confirm-bulk-delete'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;

    final repository = ref.read(transactionsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final deleted = await repository.deleteTransactions([
        for (final item in items) item.id,
      ]);
      if (!mounted) return;
      _stopSelecting();
      messenger.showMessage(
        tr('{transactions} deleted', {
          'transactions': plural(
            deleted.length,
            '1 transaction',
            '{n} transactions',
          ),
        }),
        duration: undoDuration,
        action: SnackBarAction(
          label: tr('Undo'),
          onPressed: () => repository.restoreTransactions(deleted),
        ),
      );
    } on Object catch (error) {
      messenger.showError(describeError(error));
    }
  }

  /// Transfers and balance fixes have no category and no single account.
  bool _onlyIncomeAndExpense(List<TransactionItem> items) => !items.any(
    (item) => item.type == TransactionType.transfer || item.isAdjustment,
  );

  Future<void> _bulkCategory(List<TransactionItem> items) async {
    final messenger = ScaffoldMessenger.of(context);
    final types = {for (final item in items) item.type};
    if (!_onlyIncomeAndExpense(items) || types.length != 1) {
      messenger.showError(
        tr(
          'Pick only expenses, or only income, to change their category. '
          'Transfers and balance fixes have none.',
        ),
      );
      return;
    }
    final repository = ref.read(transactionsRepositoryProvider);
    final all = await ref.read(categoriesRepositoryProvider).getCategories();
    if (!mounted) return;
    final byId = {for (final category in all) category.id: category};
    final ofType = all.where((c) => c.type == types.single.categoryType);
    final pick = await showCategoryPicker(
      context,
      title: items.length == 1
          ? tr('Move 1 transaction to')
          : tr('Move {n} transactions to', {'n': items.length}),
      categories: flattenCategoryTree(buildCategoryTree(ofType)),
      allowAdd: false,
    );
    if (pick is! CategoryPicked || !mounted) return;

    try {
      final before = await repository.changeCategories([
        for (final item in items) item.id,
      ], pick.id);
      if (!mounted) return;
      _stopSelecting();
      messenger.showMessage(
        tr('{transactions} moved to {name}', {
          'transactions': plural(
            before.length,
            '1 transaction',
            '{n} transactions',
          ),
          'name': categoryPathLabel(byId[pick.id]!, byId),
        }),
        duration: undoDuration,
        action: SnackBarAction(
          label: tr('Undo'),
          onPressed: () => repository.restoreCategories(before),
        ),
      );
    } on Object catch (error) {
      messenger.showError(describeError(error));
    }
  }

  Future<void> _bulkAccount(List<TransactionItem> items) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!_onlyIncomeAndExpense(items)) {
      messenger.showError(
        tr(
          'Pick only expenses and income to move them to another account. '
          'Transfers and balance fixes stay where they are.',
        ),
      );
      return;
    }
    final repository = ref.read(transactionsRepositoryProvider);
    final accounts = await ref.read(accountsRepositoryProvider).getAccounts();
    if (!mounted) return;
    final id = await showAccountChoice(
      context,
      title: items.length == 1
          ? tr('Move 1 transaction to')
          : tr('Move {n} transactions to', {'n': items.length}),
      accounts: accounts,
    );
    if (id == null || !mounted) return;

    try {
      final before = await repository.changeAccounts([
        for (final item in items) item.id,
      ], id);
      if (!mounted) return;
      _stopSelecting();
      messenger.showMessage(
        tr('{transactions} moved to {name}', {
          'transactions': plural(
            before.length,
            '1 transaction',
            '{n} transactions',
          ),
          'name': accounts.firstWhere((a) => a.id == id).name,
        }),
        duration: undoDuration,
        action: SnackBarAction(
          label: tr('Undo'),
          onPressed: () => repository.restoreAccounts(before),
        ),
      );
    } on Object catch (error) {
      messenger.showError(describeError(error));
    }
  }

  AppBar _selectionBar(
    List<TransactionItem> selected,
    List<TransactionItem> shown,
  ) {
    final none = selected.isEmpty;
    return AppBar(
      leading: IconButton(
        key: const ValueKey('selection-close'),
        tooltip: tr('Cancel'),
        icon: const Icon(Icons.close),
        onPressed: _stopSelecting,
      ),
      title: Text(
        tr('{n} selected', {'n': selected.length}),
        key: const ValueKey('selection-count'),
      ),
      actions: [
        IconButton(
          key: const ValueKey('selection-all'),
          tooltip: tr('Select all'),
          icon: const Icon(Icons.select_all),
          onPressed: () => setState(
            () => _selected
              ..clear()
              ..addAll(shown.map((item) => item.id)),
          ),
        ),
        IconButton(
          key: const ValueKey('selection-category'),
          tooltip: tr('Change category'),
          icon: const Icon(Icons.category_outlined),
          onPressed: none ? null : () => _bulkCategory(selected),
        ),
        IconButton(
          key: const ValueKey('selection-account'),
          tooltip: tr('Change account'),
          icon: const Icon(Icons.account_balance_wallet_outlined),
          onPressed: none ? null : () => _bulkAccount(selected),
        ),
        IconButton(
          key: const ValueKey('selection-delete'),
          tooltip: tr('Delete'),
          icon: const Icon(Icons.delete_outline),
          onPressed: none ? null : () => _bulkDelete(selected),
        ),
      ],
    );
  }

  Future<void> _edit(TransactionItem item) =>
      context.push(AppRoutes.editTransaction(item.id));

  Future<void> _delete(TransactionItem item) async {
    final repository = ref.read(transactionsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _hiddenIds.add(item.id));

    final TransactionItem? deleted;
    try {
      deleted = await repository.deleteTransaction(item.id);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _hiddenIds.remove(item.id));
      messenger.showError(describeError(error));
      return;
    }

    messenger.showMessage(
      tr('Transaction deleted'),
      duration: undoDuration,
      action: SnackBarAction(
        label: tr('Undo'),
        onPressed: () async {
          await repository.restoreTransaction(deleted ?? item);
          if (mounted) setState(() => _hiddenIds.remove(item.id));
        },
      ),
    );
  }

  Future<void> _showActions(TransactionItem item) {
    final bulk = ref.read(featuresProvider).contains(AppFeature.bulkEdit);
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (bulk)
              ListTile(
                key: const ValueKey('action-select'),
                leading: const Icon(Icons.checklist),
                title: Text(tr('Select several')),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _startSelecting(item.id);
                },
              ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(tr('Edit')),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _edit(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: Text(tr('Duplicate')),
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.push(AppRoutes.duplicateTransaction(item.id));
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(tr('Delete')),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _delete(item);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// How many of each type the list holds with everything else narrowing it
  /// but the type, so the chips tell what a tap would show.
  Map<TransactionType, int> _typeCounts(List<TransactionItem>? all) {
    final counts = <TransactionType, int>{};
    final others = applyTransactionFilter([
      for (final item in all ?? const <TransactionItem>[])
        if (!_hiddenIds.contains(item.id)) item,
    ], _filter.withType(null));
    for (final item in others) {
      counts[item.type] = (counts[item.type] ?? 0) + 1;
    }
    return counts;
  }

  /// Where a category sits (`Food › Kacha bazar`), or null for a top-level one.
  String? _pathOf(TransactionItem item, Map<int, Category> byId) {
    final id = item.categoryId;
    final parentId = item.categoryParentId;
    if (id == null || parentId == null) return null;
    final category = byId[id];
    if (category == null) return null;
    final names = categoryPathLabels(category, byId);
    return names.length < 2
        ? null
        : names.sublist(0, names.length - 1).join(' › ');
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    if (today != _today) {
      // On the current month: on to the new one. A chosen month stays.
      if (_month == monthStart(_today)) _month = monthStart(today);
      _today = today;
    }
    final now = ref.watchNow();
    final range = _filter.range ?? monthRange(_month);
    final transactions = ref.watch(transactionsInRangeProvider(range));
    final optionCount = _filter.sheetOptionCount;
    final filters = ref
        .watch(featuresProvider)
        .contains(AppFeature.searchFilters);
    // What is on the screen now, to count and to act on what is picked.
    final shownNow = applyTransactionFilter([
      for (final item in transactions.value ?? const <TransactionItem>[])
        if (!_hiddenIds.contains(item.id)) item,
    ], _filter);
    final selectedItems = [
      for (final item in shownNow)
        if (_selected.contains(item.id)) item,
    ];

    return PopScope(
      // Back leaves choosing before it leaves the screen.
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _stopSelecting();
      },
      child: Scaffold(
        appBar: _selecting
            ? _selectionBar(selectedItems, shownNow)
            : AppBar(
                title: _searching
                    ? TextField(
                        controller: _search,
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: tr('Search note, category or amount'),
                          border: InputBorder.none,
                        ),
                        onChanged: (text) =>
                            setState(() => _filter = _filter.withQuery(text)),
                      )
                    : Text(widget.title ?? tr('Transactions')),
                actions: [
                  const HelpButton('transactions'),
                  IconButton(
                    tooltip: _searching ? tr('Close search') : tr('Search'),
                    icon: Icon(_searching ? Icons.close : Icons.search),
                    onPressed: _toggleSearch,
                  ),
                  // A list opened from a report may carry a filter: the button
                  // stays then, so it can be looked at and cleared.
                  if (filters || optionCount > 0)
                    IconButton(
                      tooltip: tr('Filter'),
                      icon: Badge(
                        isLabelVisible: optionCount > 0,
                        label: Text(localizeDigits('$optionCount')),
                        child: const Icon(Icons.filter_list),
                      ),
                      onPressed: _openFilterSheet,
                    ),
                ],
              ),
        body: Column(
          children: [
            if (_filter.range case final customRange?)
              RangeBanner(
                range: customRange,
                onClear: () => setState(() => _filter = _filter.withoutRange()),
              )
            else
              MonthSwitcher(
                month: _month,
                canGoNext: _month.isBefore(monthStart(now)),
                onPrevious: () =>
                    setState(() => _month = addMonths(_month, -1)),
                onNext: () => setState(() => _month = addMonths(_month, 1)),
              ),
            TypeFilterChips(
              selected: _filter.type,
              counts: _typeCounts(transactions.value),
              onSelected: (type) =>
                  setState(() => _filter = _filter.withType(type)),
            ),
            FilterChips(
              filter: _filter,
              onRemove: (option) =>
                  setState(() => _filter = _filter.without(option)),
            ),
            Expanded(
              child: transactions.when(
                loading: () => const LoadingView(),
                error: (error, _) => ErrorView(
                  message: describeError(error),
                  onRetry: () =>
                      ref.invalidate(transactionsInRangeProvider(range)),
                ),
                data: (all) => _buildList(context, all, now),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<TransactionItem> all,
    DateTime now,
  ) {
    final present = all.where((item) => !_hiddenIds.contains(item.id)).toList();
    final shown = applyTransactionFilter(present, _filter);

    if (shown.isEmpty) {
      if (_filter.isActive) {
        return EmptyState(
          icon: Icons.search_off,
          tone: BadgeTone.blue,
          title: tr('No results'),
          message: tr('Nothing found. Try a different search or filter.'),
          action: FilledButton(
            onPressed: _clearFilters,
            child: Text(tr('Clear filters')),
          ),
        );
      }
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        tone: BadgeTone.blue,
        title: tr('Nothing recorded in {month}', {'month': monthLabel(_month)}),
        message: tr('Tap + to add one.'),
        action: FilledButton(
          onPressed: () => context.push(AppRoutes.addTransaction),
          child: Text(tr('Add transaction')),
        ),
      );
    }

    final byId = <int, Category>{
      for (final c in ref.watch(categoriesProvider(true)).value ?? const [])
        c.id: c,
    };
    final days = groupByDay(shown);
    final busiest = busiestDay(days);
    final totals = totalsOf(shown);
    final range = _filter.range ?? monthRange(_month);
    final stats = statsOf(shown, range: range, now: now);
    // Only the first rows arrive one by one, so scrolling never replays it.
    var arrived = 1;
    return WideColumns(
      lead: [
        arriving(
          0,
          TransactionSummary(
            income: totals.income,
            expense: totals.expense,
            footer: TransactionStatsRow(stats: stats),
          ),
        ),
      ],
      body: [
        for (final group in days) ...[
          DayHeader(
            group: group,
            label: dayLabel(group.day, now),
            busiest: busiest,
          ),
          for (final (index, item) in group.items.indexed)
            arriving(
              arrived++,
              GroupedRow(
                key: ValueKey('row-${item.id}'),
                first: index == 0,
                last: index == group.items.length - 1,
                child: _buildRow(context, item, _pathOf(item, byId)),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildRow(
    BuildContext context,
    TransactionItem item,
    String? categoryPath,
  ) {
    // While choosing, a tap picks the row, and there is no swiping.
    if (_selecting) {
      return TransactionTile(
        key: ValueKey('transaction-${item.id}'),
        item: item,
        categoryPath: categoryPath,
        selected: _selected.contains(item.id),
        onTap: () => _toggle(item.id),
        onLongPress: () => _toggle(item.id),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('transaction-${item.id}'),
      background: _SwipeBackground(
        color: scheme.primaryContainer,
        iconColor: scheme.onPrimaryContainer,
        icon: Icons.edit_outlined,
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: _SwipeBackground(
        color: scheme.errorContainer,
        iconColor: scheme.onErrorContainer,
        icon: Icons.delete_outline,
        alignment: Alignment.centerRight,
      ),
      // Deleting takes a longer swipe than editing, so that a thumb that only
      // scrolls does not delete a row. There is no question after it, but
      // "Undo" stays for a while.
      dismissThresholds: const {DismissDirection.endToStart: 0.6},
      // Swiping right opens the editor and snaps back; swiping left deletes.
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await _edit(item);
          return false;
        }
        return true;
      },
      onDismissed: (_) => _delete(item),
      child: TransactionTile(
        item: item,
        categoryPath: categoryPath,
        onTap: () => _edit(item),
        onLongPress: () => _showActions(item),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.iconColor,
    required this.icon,
    required this.alignment,
  });

  final Color color;
  final Color iconColor;
  final IconData icon;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Icon(icon, color: iconColor),
    );
  }
}
