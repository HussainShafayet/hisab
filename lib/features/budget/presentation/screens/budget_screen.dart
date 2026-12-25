import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/date_labels.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/month_switcher.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/core/widgets/section_header.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/core/widgets/wide_columns.dart';
import 'package:hishab/features/budget/domain/budget_insights.dart';
import 'package:hishab/features/budget/domain/budget_item.dart';
import 'package:hishab/features/budget/domain/budget_placement.dart';
import 'package:hishab/features/budget/domain/budget_progress.dart';
import 'package:hishab/features/budget/domain/safe_to_spend.dart';
import 'package:hishab/features/budget/presentation/providers/budget_providers.dart';
import 'package:hishab/features/budget/presentation/widgets/budget_cards.dart';
import 'package:hishab/features/budget/presentation/widgets/budget_entries_sheet.dart';
import 'package:hishab/features/budget/presentation/widgets/budget_limit_dialog.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/recurring/presentation/providers/recurring_providers.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/presentation/providers/transactions_providers.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  late DateTime _month = monthStart(ref.read(clockProvider)());

  /// The day the screen last saw, to move on with the calendar.
  late DateTime _today = ref.read(todayProvider);

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showMessage(text);
  }

  /// Runs [action] and shows its [ValidationException] message, if any.
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      if (mounted) _showMessage(describeError(e));
    }
  }

  Future<void> _editOverall(BudgetItem? current) async {
    final result = await showDialog<BudgetDialogResult>(
      context: context,
      builder: (context) => BudgetLimitDialog(
        title: tr('Monthly budget'),
        initialAmount: current?.setAmount,
        canRemove: current != null,
        showNoCarry: ref.read(preferencesProvider).budgetRollover,
        initialNoCarry: current?.noCarry ?? false,
      ),
    );
    if (result == null) return;
    final repository = ref.read(budgetsRepositoryProvider);
    await _run(() async {
      if (result.remove) {
        await repository.removeBudget(current!.id);
      } else {
        await repository.setBudget(
          month: _month,
          amount: result.amount!,
          noCarry: result.noCarry,
        );
      }
    });
  }

  Future<void> _editCategory(BudgetItem item) async {
    final result = await showDialog<BudgetDialogResult>(
      context: context,
      builder: (context) => BudgetLimitDialog(
        title: tr('{name} budget', {'name': item.categoryLabel}),
        initialAmount: item.setAmount,
        canRemove: true,
        showNoCarry: ref.read(preferencesProvider).budgetRollover,
        initialNoCarry: item.noCarry,
      ),
    );
    if (result == null) return;
    final repository = ref.read(budgetsRepositoryProvider);
    await _run(() async {
      if (result.remove) {
        await repository.removeBudget(item.id);
      } else {
        await repository.setBudget(
          month: _month,
          amount: result.amount!,
          categoryId: item.categoryId,
          noCarry: result.noCarry,
        );
      }
    });
  }

  Future<void> _addCategory(MonthBudget budget, {int? preselect}) async {
    final categories = await ref
        .read(categoriesRepositoryProvider)
        .getCategories();
    final hasBudget = {for (final item in budget.categories) item.categoryId};
    final byId = {for (final c in categories) c.id: c};
    final choices = [
      for (final category in flattenCategoryTree(
        buildCategoryTree(
          categories.where((c) => c.type == CategoryType.expense),
        ),
      ))
        if (!hasBudget.contains(category.id))
          (id: category.id, label: categoryPathLabel(category, byId)),
    ];
    if (!mounted) return;
    if (choices.isEmpty) {
      _showMessage(tr('Every expense category already has a budget.'));
      return;
    }

    final result = await showDialog<BudgetDialogResult>(
      context: context,
      builder: (context) => BudgetLimitDialog(
        title: tr('Add category budget'),
        categoryChoices: choices,
        initialCategoryId: preselect,
        showNoCarry: ref.read(preferencesProvider).budgetRollover,
      ),
    );
    if (result == null) return;
    await _run(
      () => ref
          .read(budgetsRepositoryProvider)
          .setBudget(
            month: _month,
            amount: result.amount!,
            categoryId: result.categoryId,
            noCarry: result.noCarry,
          ),
    );
  }

  /// The line under the carry over switch: what it does, or, while it is off,
  /// how much of last month it would have added.
  String _rolloverHint(bool on, int leftoverLastMonth) =>
      !on && leftoverLastMonth > 0
      ? tr('Last month {amount} was left. Switch on to add it to this month.', {
          'amount': formatPoisha(leftoverLastMonth),
        })
      : tr("Money you do not spend is added to next month's budget.");

  Future<void> _copyLastMonth() async {
    final previous = addMonths(_month, -1);
    await _run(() async {
      final copied = await ref
          .read(budgetsRepositoryProvider)
          .copyFromPreviousMonth(_month);
      if (!mounted) return;
      _showMessage(
        copied == 0
            ? tr('Nothing new to copy: this month already has those budgets.')
            : copied == 1
            ? tr('Copied 1 budget from {month}.', {
                'month': monthLabel(previous),
              })
            : tr('Copied {count} budgets from {month}.', {
                'count': copied,
                'month': monthLabel(previous),
              }),
      );
    });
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
    final budget = ref.watch(monthBudgetProvider(_month));

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Budget')),
        actions: [
          const HelpButton('budget'),
          PopupMenuButton<void>(
            itemBuilder: (context) => [
              PopupMenuItem(
                onTap: _copyLastMonth,
                child: Text(tr("Copy last month's budget")),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          MonthSwitcher(
            month: _month,
            // One month ahead, to plan the next month in advance.
            canGoNext: _month.isBefore(addMonths(monthStart(now), 1)),
            onPrevious: () => setState(() => _month = addMonths(_month, -1)),
            onNext: () => setState(() => _month = addMonths(_month, 1)),
          ),
          Expanded(
            child: budget.when(
              loading: () => const LoadingView(),
              error: (error, _) => ErrorView(
                message: describeError(error),
                onRetry: () => ref.invalidate(monthBudgetProvider(_month)),
              ),
              data: (data) =>
                  data.isEmpty ? _buildEmpty() : _buildContent(data, now),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return EmptyState(
      icon: Icons.account_balance_wallet_outlined,
      tone: BadgeTone.green,
      title: tr('No budget for {month}', {'month': monthLabel(_month)}),
      message: tr('Set how much you want to spend this month.'),
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: () => _editOverall(null),
            child: Text(tr('Set monthly budget')),
          ),
          TextButton(
            onPressed: _copyLastMonth,
            child: Text(tr("Copy last month's budget")),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(MonthBudget data, DateTime now) {
    // Pace, where the month may end and carry over are Standard.
    final extras = ref.watch(featureOnProvider(AppFeature.budgetExtras));
    final theme = Theme.of(context);
    final overall = data.overall;
    final rollover = ref.watch(
      preferencesProvider.select((p) => p.budgetRollover),
    );
    final leftoverLastMonth =
        ref.watch(lastMonthLeftoverProvider(_month)).value ?? 0;
    final byId = <int, Category>{
      for (final c in ref.watch(categoriesProvider(true)).value ?? const [])
        c.id: c,
    };
    final placements = budgetPlacements({
      for (final item in data.categories)
        if (item.categoryId != null) item.categoryId!: item.limit,
    }, byId);

    // What the budgets plan, and what they miss.
    final monthItems =
        ref.watch(transactionsInRangeProvider(monthRange(_month))).value ??
        const <TransactionItem>[];
    final covered = <int>{
      for (final item in data.categories)
        if (item.categoryId != null)
          ...categoryAndDescendantIds(item.categoryId!, byId.values),
    };
    final unbudgeted = unbudgetedSpending(
      monthItems,
      covered: covered,
      byId: byId,
      noCategoryName: tr('No category'),
    );

    final rules = ref.watch(recurringRulesProvider).value ?? const [];

    return WideColumns(
      lead: [
        if (overall != null)
          arriving(
            0,
            OverallBudgetCard(
              item: overall,
              month: _month,
              today: now,
              spentOnce: onceOnlySpend(
                monthItems,
                rules: rules,
                limit: overall.progress.limit,
              ),
              billsToCome: upcomingBillsThisMonth(rules, dateOnly(now)),
              showPace: extras,
              onTap: () => _editOverall(overall),
            ),
          )
        else
          Card(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: ListTile(
              key: const ValueKey('set-overall-budget'),
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: Text(tr('Set a monthly budget')),
              subtitle: Text(tr('One limit for all your spending')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _editOverall(null),
            ),
          ),
      ],
      body: [
        SectionHeader(
          tr('By category'),
          actionLabel: data.categories.isEmpty ? null : tr('Add'),
          actionKey: const ValueKey('add-category-budget'),
          onAction: () => _addCategory(data),
        ),
        if (extras &&
            data.categories.isNotEmpty &&
            monthGone(_month, now) != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              tr(
                'The line on a bar is today. A bar past it is spent faster than '
                'the days go.',
              ),
              key: const ValueKey('today-mark-note'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (data.categories.isEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text(
              tr('No category budgets yet.'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _addCategory(data),
                icon: const Icon(Icons.add),
                label: Text(tr('Add category budget')),
              ),
            ),
          ),
        ],
        for (final (index, item) in data.categories.indexed)
          arriving(
            index + 1,
            Card(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              clipBehavior: Clip.antiAlias,
              child: CategoryBudgetTile(
                key: ValueKey('budget-${item.categoryId}'),
                item: item,
                month: _month,
                today: now,
                showPace: extras,
                onTap: () => _editCategory(item),
                onShowEntries: item.categoryId == null
                    ? null
                    : () => showBudgetEntries(
                        context,
                        name: byId[item.categoryId] == null
                            ? (item.categoryLabel ?? '')
                            : categoryPathLabel(byId[item.categoryId]!, byId),
                        month: _month,
                        categoryIds: categoryAndDescendantIds(
                          item.categoryId!,
                          byId.values,
                        ),
                      ),
                placement:
                    placements[item.categoryId] ?? const BudgetPlacement(),
              ),
            ),
          ),
        if (unbudgeted.total > 0)
          UnbudgetedCard(
            spending: unbudgeted,
            onSetBudget: (id) => _addCategory(data, preselect: id),
          ),
      ],
      tail: [
        if (overall != null && data.categories.isNotEmpty)
          BudgetPlanCard(
            allocation: allocationOf(
              limit: overall.limit,
              items: data.categories,
              placements: placements,
            ),
          ),
        if (extras)
          SwitchListTile(
            key: const ValueKey('rollover-switch'),
            secondary: const Icon(Icons.redo),
            title: Text(tr('Carry over what is left')),
            subtitle: Text(_rolloverHint(rollover, leftoverLastMonth)),
            value: rollover,
            onChanged: (value) => _run(
              () => ref
                  .read(settingsRepositoryProvider)
                  .update((p) => p.copyWith(budgetRollover: value)),
            ),
          ),
      ],
    );
  }
}
