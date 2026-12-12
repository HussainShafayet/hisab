import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';

DateTime d(int y, int m, int day) => DateTime(y, m, day);

DollarEntry spent(DateTime date, int cents) =>
    DollarEntry(date: date, cents: cents, isRefund: false);

DollarEntry refund(DateTime date, int cents) =>
    DollarEntry(date: date, cents: cents, isRefund: true);

void main() {
  group('the period of a yearly allowance', () {
    final endorsed = d(2026, 3, 1);

    test('is the year from the endorsement day', () {
      final found = dollarPeriodOf(
        DollarReset.yearly,
        endorsed,
        d(2026, 12, 12),
      );
      expect(found.period, DollarPeriod(d(2026, 3, 1), d(2027, 3, 1)));
      expect(found.index, 0);
    });

    test('starts again on the day, not the day before', () {
      final before = dollarPeriodOf(
        DollarReset.yearly,
        endorsed,
        d(2027, 2, 28),
      );
      expect(before.period.end, d(2027, 3, 1));
      expect(before.index, 0);
      final on = dollarPeriodOf(DollarReset.yearly, endorsed, d(2027, 3, 1));
      expect(on.period, DollarPeriod(d(2027, 3, 1), d(2028, 3, 1)));
      expect(on.index, 1);
    });

    test('the first day is in the first period', () {
      final found = dollarPeriodOf(DollarReset.yearly, endorsed, endorsed);
      expect(found.index, 0);
      expect(found.period.start, endorsed);
    });

    test('goes back before the endorsement day', () {
      final found = dollarPeriodOf(
        DollarReset.yearly,
        endorsed,
        d(2026, 2, 15),
      );
      expect(found.period, DollarPeriod(d(2025, 3, 1), d(2026, 3, 1)));
      expect(found.index, -1);
    });

    test('an endorsement on 29 February starts again on the 28th', () {
      final leap = d(2024, 2, 29);
      final eve = dollarPeriodOf(DollarReset.yearly, leap, d(2025, 2, 27));
      expect(eve.period, DollarPeriod(d(2024, 2, 29), d(2025, 2, 28)));
      final on = dollarPeriodOf(DollarReset.yearly, leap, d(2025, 2, 28));
      expect(on.period.start, d(2025, 2, 28));
      // The next leap year has its 29th again.
      final next = dollarPeriodOf(DollarReset.yearly, leap, d(2028, 3, 1));
      expect(next.period.start, d(2028, 2, 29));
    });

    test('ignores the time of day', () {
      final found = dollarPeriodOf(
        DollarReset.yearly,
        DateTime(2026, 3, 1, 15, 30),
        DateTime(2026, 3, 1, 8),
      );
      expect(found.index, 0);
    });
  });

  group('the period of a monthly allowance', () {
    test('runs from a day of the month to the same day of the next', () {
      final found = dollarPeriodOf(
        DollarReset.monthly,
        d(2026, 1, 15),
        d(2026, 4, 20),
      );
      expect(found.period, DollarPeriod(d(2026, 4, 15), d(2026, 5, 15)));
      expect(found.index, 3);
    });

    test('an endorsement on the 31st uses the last day of a short month', () {
      final start = d(2026, 1, 31);
      final eve = dollarPeriodOf(DollarReset.monthly, start, d(2026, 2, 27));
      expect(eve.period, DollarPeriod(d(2026, 1, 31), d(2026, 2, 28)));
      final on = dollarPeriodOf(DollarReset.monthly, start, d(2026, 2, 28));
      expect(on.period, DollarPeriod(d(2026, 2, 28), d(2026, 3, 31)));
      final march = dollarPeriodOf(DollarReset.monthly, start, d(2026, 3, 31));
      expect(march.period.start, d(2026, 3, 31));
    });

    test('works across the new year', () {
      final found = dollarPeriodOf(
        DollarReset.monthly,
        d(2026, 11, 10),
        d(2027, 1, 5),
      );
      expect(found.period, DollarPeriod(d(2026, 12, 10), d(2027, 1, 10)));
    });
  });

  group('the allowance', () {
    DollarAllowance? allowance({
      DollarReset reset = DollarReset.yearly,
      int limit = 30000,
      DateTime? today,
      DateTime? endorsedOn,
      int usedBefore = 0,
      List<DollarEntry> entries = const [],
    }) => dollarAllowanceOf(
      limit: limit,
      reset: reset,
      today: today ?? d(2026, 6, 1),
      endorsedOn: endorsedOn ?? d(2026, 3, 1),
      usedBefore: usedBefore,
      entries: entries,
    );

    test('subtracts what was spent', () {
      final a = allowance(
        entries: [spent(d(2026, 4, 1), 2500), spent(d(2026, 5, 1), 1000)],
      )!;
      expect(a.used, 3500);
      expect(a.left, 26500);
      expect(a.isOver, isFalse);
    });

    test('a refund gives dollars back', () {
      final a = allowance(
        entries: [spent(d(2026, 4, 1), 2500), refund(d(2026, 4, 5), 1000)],
      )!;
      expect(a.used, 1500);
    });

    test('used never goes below zero', () {
      final a = allowance(entries: [refund(d(2026, 4, 5), 1000)])!;
      expect(a.used, 0);
      expect(a.left, 30000);
    });

    test('entries of another period do not count', () {
      final a = allowance(
        today: d(2027, 4, 1),
        entries: [spent(d(2026, 4, 1), 2500), spent(d(2027, 3, 5), 700)],
      )!;
      expect(a.used, 700);
    });

    test('what was used before counts in the first period only', () {
      final first = allowance(usedBefore: 5000)!;
      expect(first.used, 5000);
      final second = allowance(usedBefore: 5000, today: d(2027, 3, 2))!;
      expect(second.used, 0);
    });

    test(
      'a card with no reset counts everything, and what was used before',
      () {
        final a = allowance(
          reset: DollarReset.never,
          usedBefore: 5000,
          today: d(2031, 1, 1),
          entries: [spent(d(2026, 4, 1), 2500), spent(d(2029, 1, 1), 1000)],
        )!;
        expect(a.used, 8500);
        expect(a.period, isNull);
        expect(a.daysUntilReset(d(2031, 1, 1)), isNull);
      },
    );

    test('is over when more than the allowance was used', () {
      final a = allowance(
        limit: 10000,
        entries: [spent(d(2026, 4, 1), 12000)],
      )!;
      expect(a.isOver, isTrue);
      expect(a.left, -2000);
      expect(a.usage, 1.0);
    });

    test('is nearly used from four fifths', () {
      final low = allowance(
        limit: 10000,
        entries: [spent(d(2026, 4, 1), 7900)],
      )!;
      expect(low.isNearlyUsed, isFalse);
      final high = allowance(
        limit: 10000,
        entries: [spent(d(2026, 4, 1), 8000)],
      )!;
      expect(high.isNearlyUsed, isTrue);
      final over = allowance(
        limit: 10000,
        entries: [spent(d(2026, 4, 1), 11000)],
      )!;
      expect(over.isNearlyUsed, isFalse);
    });

    test('says how many days until it starts again', () {
      final a = allowance(today: d(2026, 12, 12))!;
      expect(a.daysUntilReset(d(2026, 12, 12)), 79);
    });

    test('a credit line is not an allowance', () {
      expect(allowance(reset: DollarReset.bill), isNull);
    });
  });

  test('the choices are found by name', () {
    for (final reset in DollarReset.values) {
      expect(DollarReset.fromName(reset.name), reset);
    }
    expect(DollarReset.fromName(null), isNull);
    expect(DollarReset.fromName('weekly'), isNull);
  });
}
