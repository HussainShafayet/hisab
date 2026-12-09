import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/budget/data/budgets_repository.dart';
import 'package:hishab/features/dashboard/domain/dashboard_data.dart';
import 'package:hishab/features/dashboard/domain/money_lasts.dart';
import 'package:hishab/features/reports/data/reports_repository.dart';
import 'package:hishab/features/transactions/data/transactions_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// Gathers what the Home screen shows.
class DashboardRepository {
  DashboardRepository(AppDatabase db)
    : _reports = ReportsRepository(db),
      _accounts = AccountsRepository(db),
      _budgets = BudgetsRepository(db),
      _transactions = TransactionsRepository(db);

  final ReportsRepository _reports;
  final AccountsRepository _accounts;
  final BudgetsRepository _budgets;
  final TransactionsRepository _transactions;

  /// The dashboard as of [now]: this month, today, and this week, which
  /// starts on [firstWeekday] (a `DateTime.weekday`, Sunday by default).
  Future<DashboardData> load(
    DateTime now, {
    int firstWeekday = DateTime.sunday,
  }) async {
    final month = monthRange(now);
    final today = dateOnly(now);
    final weekStart = startOfWeek(now, firstWeekday: firstWeekday);

    DateRange days(DateTime start, int count) => (
      start: start,
      end: DateTime(start.year, start.month, start.day + count),
    );

    final topCategories = await _reports.expenseByCategory(month);
    // What each day of the month cost, for the line on the top card.
    final daily = List.filled(today.day, 0);
    final items = await _transactions.getBetween(
      month.start,
      DateTime(today.year, today.month, today.day + 1),
    );
    for (final item in items) {
      if (item.isAdjustment || item.type != TransactionType.expense) continue;
      daily[item.date.toLocal().day - 1] += item.amount;
    }
    // The spending of the last full days, for "how long the money lasts".
    final first = await _reports.firstEntryDate();
    var historyDays = 0;
    var recentSpent = 0;
    if (first != null) {
      final windowStart = DateTime(
        today.year,
        today.month,
        today.day - moneyLastsWindowDays,
      );
      final firstDay = dateOnly(first.toLocal());
      final from = firstDay.isAfter(windowStart) ? firstDay : windowStart;
      historyDays = daysBetween(from, today);
      if (historyDays > 0) {
        recentSpent = (await _reports.totals((start: from, end: today)))
            .expense;
      }
    }
    return DashboardData(
      recentSpent: recentSpent,
      historyDays: historyDays,
      month: month.start,
      monthTotals: await _reports.totals(month),
      totalBalance: await _accounts.totalBalance(),
      overallBudget: await _budgets.overallBudget(now),
      todayExpense: (await _reports.totals(days(today, 1))).expense,
      weekExpense: (await _reports.totals(days(weekStart, 7))).expense,
      topCategories: topCategories.take(3).toList(),
      recent: await _reports.recentTransactions(),
      dailyExpense: daily,
    );
  }
}
