import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/dashboard/domain/money_lasts.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

final today = DateTime(2026, 10, 11, 14, 30);

RecurringRule rule({
  int id = 1,
  String title = 'Salary',
  TransactionType type = TransactionType.income,
  required DateTime nextDue,
  DateTime? endDate,
  bool paused = false,
}) => RecurringRule(
  id: id,
  title: title,
  type: type,
  amount: 5000000,
  accountId: 1,
  categoryId: 1,
  frequency: RecurrenceFrequency.monthly,
  startDate: DateTime(2026, 1, 1),
  nextDue: nextDue,
  endDate: endDate,
  autoAdd: false,
  remind: true,
  isPaused: paused,
);

void main() {
  group('how long the money lasts', () {
    test('divides the balance by the daily average', () {
      // ৳9,000 over 30 days is ৳300 a day; ৳30,000 lasts 100 days.
      final lasts = moneyLastsOf(
        balance: 3000000,
        spent: 900000,
        historyDays: 30,
        today: today,
      );

      expect(lasts.state, MoneyLastsState.estimate);
      expect(lasts.perDay, 30000);
      expect(lasts.days, 100);
      expect(lasts.countedDays, 30);
      expect(lasts.runsOutOn, DateTime(2027, 1, 19));
      expect(lasts.overAYear, isFalse);
      expect(lasts.nextIncome, isNull);
    });

    test('rounds the daily rate up, so a small spender is never free', () {
      final lasts = moneyLastsOf(
        balance: 1000,
        spent: 100,
        historyDays: 30,
        today: today,
      );

      expect(lasts.perDay, 4);
      expect(lasts.days, 250);
    });

    test('is too early with less than a week written down', () {
      for (final days in [0, 6]) {
        final lasts = moneyLastsOf(
          balance: 3000000,
          spent: 900000,
          historyDays: days,
          today: today,
        );
        expect(lasts.state, MoneyLastsState.tooEarly);
        expect(lasts.countedDays, days);
        expect(lasts.isEstimate, isFalse);
      }
      expect(
        moneyLastsOf(
          balance: 3000000,
          spent: 900000,
          historyDays: 7,
          today: today,
        ).state,
        MoneyLastsState.estimate,
      );
    });

    test('says so when the accounts hold nothing', () {
      for (final balance in [0, -500]) {
        expect(
          moneyLastsOf(
            balance: balance,
            spent: 900000,
            historyDays: 30,
            today: today,
          ).state,
          MoneyLastsState.noMoney,
        );
      }
    });

    test('has nothing to count from when nothing was spent', () {
      final lasts = moneyLastsOf(
        balance: 3000000,
        spent: 0,
        historyDays: 30,
        today: today,
      );

      expect(lasts.state, MoneyLastsState.noSpending);
      expect(lasts.countedDays, 30);
    });

    test('says more than a year without a day', () {
      final lasts = moneyLastsOf(
        balance: 100000000,
        spent: 30000,
        historyDays: 30,
        today: today,
      );

      expect(lasts.overAYear, isTrue);
      expect(lasts.runsOutOn, isNull);
      expect(lasts.isTight, isFalse);
    });
  });

  group('against the next income', () {
    final salary = rule(nextDue: DateTime(2026, 11, 1));

    test('the money reaches it', () {
      final lasts = moneyLastsOf(
        balance: 3000000,
        spent: 900000,
        historyDays: 30,
        today: today,
        rules: [salary],
      );

      expect(lasts.nextIncome!.title, 'Salary');
      expect(lasts.nextIncome!.daysAway, 21);
      expect(lasts.shortBy, 0);
      expect(lasts.isTight, isFalse);
    });

    test('the money runs out before it', () {
      // ৳300 a day and ৳3,000: 10 days, the salary is 21 days away.
      final lasts = moneyLastsOf(
        balance: 300000,
        spent: 900000,
        historyDays: 30,
        today: today,
        rules: [salary],
      );

      expect(lasts.days, 10);
      expect(lasts.shortBy, 11);
      expect(lasts.isTight, isTrue);
    });

    test('with no income to wait for, under 15 days is tight', () {
      MoneyLasts withBalance(int balance) => moneyLastsOf(
        balance: balance,
        spent: 900000,
        historyDays: 30,
        today: today,
      );

      expect(withBalance(14 * 30000).isTight, isTrue);
      expect(withBalance(15 * 30000).isTight, isFalse);
    });

    test('the soonest running income counts, and nothing else', () {
      final next = nextIncomeOf([
        rule(id: 1, title: 'Later', nextDue: DateTime(2026, 12, 1)),
        rule(
          id: 2,
          title: 'Paused',
          nextDue: DateTime(2026, 10, 20),
          paused: true,
        ),
        rule(
          id: 3,
          title: 'Rent',
          type: TransactionType.expense,
          nextDue: DateTime(2026, 10, 15),
        ),
        rule(
          id: 4,
          title: 'Ended',
          nextDue: DateTime(2026, 10, 25),
          endDate: DateTime(2026, 10, 24),
        ),
        // Already due: it waits in Due now, or was added by itself.
        rule(id: 5, title: 'Waiting', nextDue: DateTime(2026, 10, 11)),
        rule(id: 6, title: 'Soon', nextDue: DateTime(2026, 10, 30)),
        rule(id: 7, title: 'Soon too', nextDue: DateTime(2026, 10, 30)),
      ], today);

      expect(next!.title, 'Soon');
      expect(next.day, DateTime(2026, 10, 30));
      expect(next.daysAway, 19);
      expect(nextIncomeOf(const [], today), isNull);
    });
  });
}
