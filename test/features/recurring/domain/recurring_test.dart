import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

RecurringRule rule({
  int id = 1,
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
  DateTime? start,
  DateTime? nextDue,
  DateTime? endDate,
  bool autoAdd = false,
  bool remind = true,
  bool paused = false,
}) {
  final first = start ?? DateTime(2026, 8, 5);
  return RecurringRule(
    id: id,
    title: 'Rent',
    type: TransactionType.expense,
    amount: 1500000,
    accountId: 1,
    categoryId: 1,
    frequency: frequency,
    startDate: first,
    nextDue: nextDue ?? first,
    endDate: endDate,
    autoAdd: autoAdd,
    remind: remind,
    isPaused: paused,
  );
}

// Sunday 11 October 2026.
final today = DateTime(2026, 10, 11, 14, 30);

void main() {
  group('nextOccurrence', () {
    test('weekly is seven days later, across months', () {
      final next = nextOccurrence(
        DateTime(2026, 10, 28),
        RecurrenceFrequency.weekly,
        DateTime(2026, 10, 7),
      );

      expect(next, DateTime(2026, 11, 4));
    });

    test('monthly keeps the day of the month', () {
      final next = nextOccurrence(
        DateTime(2026, 10, 5),
        RecurrenceFrequency.monthly,
        DateTime(2026, 8, 5),
      );

      expect(next, DateTime(2026, 11, 5));
    });

    test('monthly goes into the next year in December', () {
      final next = nextOccurrence(
        DateTime(2026, 12, 15),
        RecurrenceFrequency.monthly,
        DateTime(2026, 1, 15),
      );

      expect(next, DateTime(2027, 1, 15));
    });

    test(
      'monthly uses the last day of a shorter month and then comes back',
      () {
        final anchor = DateTime(2026, 1, 31);

        final february = nextOccurrence(
          DateTime(2026, 1, 31),
          RecurrenceFrequency.monthly,
          anchor,
        );
        final march = nextOccurrence(
          february,
          RecurrenceFrequency.monthly,
          anchor,
        );
        final april = nextOccurrence(
          march,
          RecurrenceFrequency.monthly,
          anchor,
        );

        expect(february, DateTime(2026, 2, 28));
        expect(march, DateTime(2026, 3, 31));
        expect(april, DateTime(2026, 4, 30));
      },
    );

    test('monthly handles a leap year', () {
      final next = nextOccurrence(
        DateTime(2028, 1, 31),
        RecurrenceFrequency.monthly,
        DateTime(2028, 1, 31),
      );

      expect(next, DateTime(2028, 2, 29));
    });

    test('yearly keeps the month and day', () {
      final next = nextOccurrence(
        DateTime(2026, 3, 20),
        RecurrenceFrequency.yearly,
        DateTime(2025, 3, 20),
      );

      expect(next, DateTime(2027, 3, 20));
    });

    test('yearly uses the 28th for 29 February in a year without one', () {
      final anchor = DateTime(2024, 2, 29);

      final y2025 = nextOccurrence(anchor, RecurrenceFrequency.yearly, anchor);
      final y2028 = nextOccurrence(
        DateTime(2027, 2, 28),
        RecurrenceFrequency.yearly,
        anchor,
      );

      expect(y2025, DateTime(2025, 2, 28));
      expect(y2028, DateTime(2028, 2, 29));
    });
  });

  group('RecurringRule', () {
    test('is active unless it is paused or has ended', () {
      expect(rule().isActive, isTrue);
      expect(rule(paused: true).isActive, isFalse);
      expect(
        rule(
          nextDue: DateTime(2026, 11, 5),
          endDate: DateTime(2026, 10, 31),
        ).isActive,
        isFalse,
      );
    });

    test('has ended only when the next day is after the end', () {
      expect(
        rule(
          nextDue: DateTime(2026, 10, 31),
          endDate: DateTime(2026, 10, 31),
        ).isFinished,
        isFalse,
      );
      expect(
        rule(
          nextDue: DateTime(2026, 11, 1),
          endDate: DateTime(2026, 10, 31),
        ).isFinished,
        isTrue,
      );
      expect(rule().isFinished, isFalse);
    });
  });

  group('dueDates', () {
    test('lists every day from the next due one up to today', () {
      final dates = dueDates(rule(), today);

      expect(dates, [
        DateTime(2026, 8, 5),
        DateTime(2026, 9, 5),
        DateTime(2026, 10, 5),
      ]);
    });

    test('includes today, and nothing after it', () {
      expect(dueDates(rule(nextDue: DateTime(2026, 10, 11)), today), [
        DateTime(2026, 10, 11),
      ]);
      expect(dueDates(rule(nextDue: DateTime(2026, 10, 12)), today), isEmpty);
    });

    test('stops at the end day', () {
      final dates = dueDates(rule(endDate: DateTime(2026, 9, 5)), today);

      expect(dates, [DateTime(2026, 8, 5), DateTime(2026, 9, 5)]);
    });

    test('is limited, so a very old rule cannot make endless transactions', () {
      final weekly = rule(
        frequency: RecurrenceFrequency.weekly,
        start: DateTime(2020, 1, 1),
      );

      expect(dueDates(weekly, today).length, 60);
      expect(dueDates(weekly, today, limit: 5).length, 5);
    });
  });

  group('dueItemsOf', () {
    test('has one item per rule, with the oldest day and how many more', () {
      final items = dueItemsOf([rule()], today);

      expect(items.single.due, DateTime(2026, 8, 5));
      expect(items.single.more, 2);
    });

    test('leaves out rules that are not due yet and paused ones', () {
      final items = dueItemsOf([
        rule(id: 1, nextDue: DateTime(2026, 11, 5)),
        rule(id: 2, paused: true),
        rule(id: 3, nextDue: DateTime(2026, 10, 11)),
      ], today);

      expect(items.map((i) => i.rule.id), [3]);
      expect(items.single.more, 0);
    });

    test('lists the oldest first, then by id', () {
      final items = dueItemsOf([
        rule(id: 3, nextDue: DateTime(2026, 10, 9)),
        rule(id: 1, nextDue: DateTime(2026, 10, 9)),
        rule(id: 2, nextDue: DateTime(2026, 10, 1)),
      ], today);

      expect(items.map((i) => i.rule.id), [2, 1, 3]);
    });
  });

  group('upcomingReminders', () {
    test('has the next days of a rule, from today on', () {
      final planned = upcomingReminders([
        rule(start: DateTime(2026, 8, 15), nextDue: DateTime(2026, 10, 15)),
      ], today);

      expect(planned.map((p) => p.day), [
        DateTime(2026, 10, 15),
        DateTime(2026, 11, 15),
        DateTime(2026, 12, 15),
      ]);
      expect(planned.map((p) => p.index), [0, 1, 2]);
    });

    test('skips the days that are already past', () {
      final planned = upcomingReminders([rule()], today);

      // 5 Aug, 5 Sep and 5 Oct are past: they are in the due list.
      expect(planned.first.day, DateTime(2026, 11, 5));
    });

    test('includes today', () {
      final planned = upcomingReminders([
        rule(nextDue: DateTime(2026, 10, 11)),
      ], today);

      expect(planned.first.day, DateTime(2026, 10, 11));
    });

    test('stops at the end day', () {
      final planned = upcomingReminders([
        rule(
          start: DateTime(2026, 8, 15),
          nextDue: DateTime(2026, 10, 15),
          endDate: DateTime(2026, 11, 20),
        ),
      ], today);

      expect(planned.map((p) => p.day), [
        DateTime(2026, 10, 15),
        DateTime(2026, 11, 15),
      ]);
    });

    test('leaves out rules that are paused, ended or do not ask', () {
      final planned = upcomingReminders([
        rule(id: 1, nextDue: DateTime(2026, 10, 15), paused: true),
        rule(id: 3, nextDue: DateTime(2026, 10, 15), remind: false),
        rule(
          id: 4,
          nextDue: DateTime(2026, 11, 15),
          endDate: DateTime(2026, 10, 31),
        ),
      ], today);

      expect(planned, isEmpty);
    });

    test('reminds a rule that adds itself too, so the app gets opened', () {
      final planned = upcomingReminders([
        rule(id: 2, nextDue: DateTime(2026, 10, 15), autoAdd: true),
      ], today);

      expect(planned, hasLength(3));
    });

    test('a weekly rule is reminded for weeks ahead, not only three', () {
      final planned = upcomingReminders([
        rule(
          id: 1,
          nextDue: DateTime(2026, 10, 12),
          frequency: RecurrenceFrequency.weekly,
        ),
      ], today);

      // Nine weeks, the most a rule has: 12 Oct to 7 Dec.
      expect(planned, hasLength(9));
      expect(planned.last.day, DateTime(2026, 12, 7));
      expect(planned.map((p) => p.index), [0, 1, 2, 3, 4, 5, 6, 7, 8]);
    });

    test('mixes rules in order of day', () {
      final planned = upcomingReminders(
        [
          rule(id: 1, nextDue: DateTime(2026, 10, 20)),
          rule(id: 2, nextDue: DateTime(2026, 10, 12)),
        ],
        today,
        perRule: 1,
      );

      expect(planned.map((p) => p.rule.id), [2, 1]);
    });

    test('is limited to the most the phone can schedule', () {
      final rules = [
        for (var i = 1; i <= 30; i++)
          rule(id: i, nextDue: DateTime(2026, 10, 12 + i % 10)),
      ];

      expect(upcomingReminders(rules, today).length, 60);
      expect(upcomingReminders(rules, today, maxTotal: 5).length, 5);
    });
  });

  group('nextDayAfter', () {
    RecurringRule monthly({required DateTime nextDue, DateTime? end}) =>
        RecurringRule(
          id: 1,
          title: 'Rent',
          type: TransactionType.expense,
          amount: 100,
          accountId: 1,
          categoryId: 1,
          frequency: RecurrenceFrequency.monthly,
          startDate: DateTime(2026, 9, 1),
          nextDue: nextDue,
          endDate: end,
          autoAdd: false,
          remind: false,
          isPaused: false,
        );

    test('goes past the waiting days to one still to come', () {
      final rule = monthly(nextDue: DateTime(2026, 11, 1));

      expect(
        nextDayAfter(rule, DateTime(2026, 12, 1, 10)),
        DateTime(2027, 1, 1),
      );
    });

    test('is the next day itself when that is still to come', () {
      final rule = monthly(nextDue: DateTime(2026, 12, 1));

      expect(nextDayAfter(rule, DateTime(2026, 11, 30)), DateTime(2026, 12, 1));
    });

    test('is nothing when the rule ends first', () {
      final rule = monthly(
        nextDue: DateTime(2026, 11, 1),
        end: DateTime(2026, 12, 1),
      );

      expect(nextDayAfter(rule, DateTime(2026, 12, 1)), isNull);
    });
  });

  group('the days of a schedule', () {
    test('firstDayFrom gives the first one on or after a day', () {
      expect(
        firstDayFrom(
          DateTime(2026, 1, 31),
          RecurrenceFrequency.monthly,
          DateTime(2026, 2, 10),
        ),
        DateTime(2026, 2, 28),
      );
      expect(
        firstDayFrom(
          DateTime(2026, 10, 5),
          RecurrenceFrequency.weekly,
          DateTime(2026, 10, 5),
        ),
        DateTime(2026, 10, 5),
      );
    });

    test('daysGone counts the days before today, up to a limit', () {
      final today = DateTime(2026, 10, 11);
      expect(
        daysGone(DateTime(2026, 1, 5), RecurrenceFrequency.monthly, today),
        10,
      );
      expect(
        daysGone(DateTime(2026, 10, 11), RecurrenceFrequency.weekly, today),
        0,
      );
      expect(
        daysGone(
          DateTime(2020, 1, 1),
          RecurrenceFrequency.weekly,
          today,
          limit: 60,
        ),
        60,
      );
      expect(
        daysGone(
          DateTime(2026, 1, 5),
          RecurrenceFrequency.monthly,
          today,
          from: DateTime(2026, 9, 1),
        ),
        2,
      );
    });
  });

  group('changing the day of a rule', () {
    // Paid on 5 Dec: it waits for 5 Jan.
    final paid = rule(
      start: DateTime(2026, 11, 5),
      nextDue: DateTime(2027, 1, 5),
    );
    DateTime restart(DateTime start, [RecurringRule? old]) =>
        restartDay(old ?? paid, start, (old ?? paid).frequency);

    test('a later day of a paid month waits for the next month', () {
      expect(restart(DateTime(2026, 11, 25)), DateTime(2027, 1, 25));
    });

    test('an earlier day goes on in the month not paid yet', () {
      final late = rule(
        start: DateTime(2026, 10, 28),
        nextDue: DateTime(2026, 12, 28),
      );
      // 28 Nov was paid; December was not.
      expect(restart(DateTime(2026, 10, 2), late), DateTime(2026, 12, 2));
    });

    test('a weekly day does not come twice in one week', () {
      // Paid Monday 7 Dec; moved to Thursdays.
      final weekly = rule(
        frequency: RecurrenceFrequency.weekly,
        start: DateTime(2026, 11, 30),
        nextDue: DateTime(2026, 12, 14),
      );
      expect(
        restartDay(
          weekly,
          DateTime(2026, 12, 3),
          RecurrenceFrequency.weekly,
          firstWeekday: DateTime.monday,
        ),
        DateTime(2026, 12, 17),
      );
      // Paid Thursday 10 Dec; moved to Mondays: next week's Monday.
      final thursday = rule(
        frequency: RecurrenceFrequency.weekly,
        start: DateTime(2026, 12, 3),
        nextDue: DateTime(2026, 12, 17),
      );
      expect(
        restartDay(
          thursday,
          DateTime(2026, 11, 30),
          RecurrenceFrequency.weekly,
          firstWeekday: DateTime.monday,
        ),
        DateTime(2026, 12, 14),
      );
    });

    test('with nothing paid yet it starts on the new first day', () {
      expect(restart(DateTime(2026, 9, 1), rule()), DateTime(2026, 9, 1));
    });

    test('nextDueOnSave keeps the day when the schedule did not change', () {
      expect(
        nextDueOnSave(
          old: paid,
          start: paid.startDate,
          frequency: paid.frequency,
          countFrom: DateTime(2027, 3, 1),
        ),
        DateTime(2027, 1, 5),
      );
      // A new rule: from its first day, or from the day given.
      expect(
        nextDueOnSave(
          start: DateTime(2026, 8, 5),
          frequency: RecurrenceFrequency.monthly,
          countFrom: DateTime(2026, 10, 11),
        ),
        DateTime(2026, 11, 5),
      );
    });
  });
}
