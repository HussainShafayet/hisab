import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// The days of spending the daily rate is taken from, at most.
const moneyLastsWindowDays = 30;

/// With fewer days than this written down it is too early to tell.
const moneyLastsMinDays = 7;

/// Longer than this is only said as "more than a year".
const moneyLastsMaxDays = 365;

/// With no income to wait for, less than this many days is called tight.
const moneyLastsTightDays = 15;

enum MoneyLastsState {
  /// Less than [moneyLastsMinDays] days are written down (none at all: the
  /// card stays away).
  tooEarly,

  /// The accounts hold nothing to count.
  noMoney,

  /// Nothing was spent in the days counted.
  noSpending,

  /// There is a number of days.
  estimate,
}

/// The next income a recurring rule brings.
class NextIncome {
  const NextIncome({
    required this.title,
    required this.day,
    required this.daysAway,
  });

  final String title;
  final DateTime day;
  final int daysAway;
}

/// How long the money in the accounts lasts at the pace it was spent lately.
class MoneyLasts {
  const MoneyLasts({
    required this.state,
    this.perDay = 0,
    this.days = 0,
    this.countedDays = 0,
    this.runsOutOn,
    this.nextIncome,
  });

  final MoneyLastsState state;

  /// Spent a day on average, in poisha.
  final int perDay;

  /// Whole days the money lasts.
  final int days;

  /// The days the daily rate was taken from.
  final int countedDays;

  /// Around the day the money is used up; null when it lasts more than a year.
  final DateTime? runsOutOn;

  /// The next income that is coming, if a recurring rule has one.
  final NextIncome? nextIncome;

  bool get isEstimate => state == MoneyLastsState.estimate;

  bool get overAYear => isEstimate && days > moneyLastsMaxDays;

  /// Days the money runs out before [nextIncome] comes; 0 when it reaches it
  /// or there is no income to wait for.
  int get shortBy {
    final income = nextIncome;
    if (!isEstimate || income == null) return 0;
    return income.daysAway > days ? income.daysAway - days : 0;
  }

  /// The money will not reach the next income, or (with none known) is down
  /// to a few days.
  bool get isTight {
    if (!isEstimate) return false;
    return nextIncome == null ? days < moneyLastsTightDays : shortBy > 0;
  }
}

/// How long [balance] lasts. The daily rate is [spent] (poisha) over the
/// [historyDays] full days before [today] that were written down (at most
/// [moneyLastsWindowDays]). [rules] only give the next income to compare with.
MoneyLasts moneyLastsOf({
  required int balance,
  required int spent,
  required int historyDays,
  required DateTime today,
  List<RecurringRule> rules = const [],
}) {
  if (historyDays < moneyLastsMinDays) {
    return MoneyLasts(
      state: MoneyLastsState.tooEarly,
      countedDays: historyDays,
    );
  }
  if (balance <= 0) {
    return MoneyLasts(state: MoneyLastsState.noMoney, countedDays: historyDays);
  }
  if (spent <= 0) {
    return MoneyLasts(
      state: MoneyLastsState.noSpending,
      countedDays: historyDays,
    );
  }
  // Rounded up, so a small spender never gets a rate of nothing.
  final perDay = (spent + historyDays - 1) ~/ historyDays;
  final days = balance ~/ perDay;
  final day = dateOnly(today);
  return MoneyLasts(
    state: MoneyLastsState.estimate,
    perDay: perDay,
    days: days,
    countedDays: historyDays,
    runsOutOn: days > moneyLastsMaxDays
        ? null
        : DateTime(day.year, day.month, day.day + days),
    nextIncome: nextIncomeOf(rules, day),
  );
}

/// The soonest income still to come after [today] from the rules that are
/// running (not paused, not past their end day). A day that is already due
/// is left out: it waits in "Due now" or is added by itself.
NextIncome? nextIncomeOf(List<RecurringRule> rules, DateTime today) {
  final first = dateOnly(today);
  RecurringRule? best;
  for (final rule in rules) {
    if (rule.isPaused || rule.type != TransactionType.income) continue;
    if (!rule.nextDue.isAfter(first)) continue;
    final end = rule.endDate;
    if (end != null && rule.nextDue.isAfter(end)) continue;
    if (best == null ||
        rule.nextDue.isBefore(best.nextDue) ||
        (rule.nextDue == best.nextDue && rule.id < best.id)) {
      best = rule;
    }
  }
  if (best == null) return null;
  return NextIncome(
    title: best.title,
    day: best.nextDue,
    daysAway: daysBetween(first, best.nextDue),
  );
}
