import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/feature_offer.dart';

final now = DateTime(2026, 10, 11, 14, 30);

EntryHint entry({
  String note = '',
  int amount = 5000,
  int? category = 1,
  bool expense = true,
  DateTime? date,
}) => EntryHint(
  date: date ?? now.subtract(const Duration(days: 3)),
  amount: amount,
  categoryId: category,
  note: note,
  isExpense: expense,
);

/// [count] plain entries, so there are enough to be offered anything.
List<EntryHint> filler([int count = 12]) => [
  for (var i = 0; i < count; i++) entry(amount: 1000 + i),
];

/// A bill of [amount] on the 5th of the months [months] ago.
List<EntryHint> bill(int amount, List<int> months, {int category = 7}) => [
  for (final ago in months)
    entry(
      amount: amount,
      category: category,
      date: DateTime(now.year, now.month - ago, 5),
    ),
];

AppFeature? offer(
  List<EntryHint> entries, {
  Set<AppFeature> on = const {},
  FeatureOverrides overrides = const FeatureOverrides(),
  OfferHistory history = const OfferHistory(),
}) => nextFeatureOffer(
  on: on,
  overrides: overrides,
  entries: entries,
  history: history,
  now: now,
);

void main() {
  group('what the entries say', () {
    test('two notes about dhar or baki suggest Loans', () {
      expect(
        offerSignal(AppFeature.loans, [
          entry(note: 'Dhar to Rahim'),
          entry(note: 'rent baki'),
        ]),
        isTrue,
      );
      expect(
        offerSignal(AppFeature.loans, [
          entry(note: 'ধার দিলাম'),
          entry(note: 'বাকি আছে'),
        ]),
        isTrue,
      );
    });

    test('one note is not enough for Loans, nor is part of a word', () {
      expect(
        offerSignal(AppFeature.loans, [entry(note: 'dhar'), entry(note: '')]),
        isFalse,
      );
      expect(
        offerSignal(AppFeature.loans, [
          entry(note: 'dharmik book'),
          entry(note: 'bakirkhan'),
          entry(note: 'lender'),
        ]),
        isFalse,
      );
    });

    test('one note about zakat is enough', () {
      expect(
        offerSignal(AppFeature.zakat, [entry(note: 'Zakat for 2026')]),
        isTrue,
      );
      expect(offerSignal(AppFeature.zakat, [entry(note: 'যাকাত')]), isTrue);
      expect(offerSignal(AppFeature.zakat, [entry(note: 'tea')]), isFalse);
    });

    test('two notes about DPS or FDR suggest Investments', () {
      expect(
        offerSignal(AppFeature.investments, [
          entry(note: 'DPS instalment'),
          entry(note: 'FDR'),
        ]),
        isTrue,
      );
      expect(
        offerSignal(AppFeature.investments, [entry(note: 'DPS')]),
        isFalse,
      );
    });

    test('a note about gold suggests Gold & silver', () {
      expect(
        offerSignal(AppFeature.metals, [entry(note: 'Gold ring')]),
        isTrue,
      );
      expect(offerSignal(AppFeature.metals, [entry(note: 'সোনা')]), isTrue);
      expect(offerSignal(AppFeature.metals, [entry(note: 'golden')]), isFalse);
    });

    test('the same bill in three months suggests Recurring', () {
      expect(
        offerSignal(AppFeature.recurring, bill(150000, [0, 1, 2])),
        isTrue,
      );
    });

    test('two months, a small amount or income is not a bill', () {
      expect(offerSignal(AppFeature.recurring, bill(150000, [0, 1])), isFalse);
      expect(
        offerSignal(AppFeature.recurring, bill(20000, [0, 1, 2])),
        isFalse,
      );
      expect(
        offerSignal(AppFeature.recurring, [
          for (final ago in [0, 1, 2])
            entry(
              amount: 150000,
              expense: false,
              date: DateTime(now.year, now.month - ago, 5),
            ),
        ]),
        isFalse,
      );
    });

    test('a thing bought every day is not a bill', () {
      final daily = [
        for (final ago in [0, 1, 2])
          for (var day = 1; day <= 5; day++)
            entry(
              amount: 40000,
              category: 3,
              date: DateTime(now.year, now.month - ago, day),
            ),
      ];

      expect(offerSignal(AppFeature.recurring, daily), isFalse);
    });

    test('a feature that is not offered has no signal', () {
      expect(offerSignal(AppFeature.goals, [entry(note: 'goal')]), isFalse);
    });
  });

  group('the record of Not now', () {
    test('is saved and read back', () {
      final history = const OfferHistory()
          .dismissed(AppFeature.loans, DateTime(2026, 10, 1, 9))
          .dismissed(AppFeature.zakat, DateTime(2026, 10, 5))
          .dismissed(AppFeature.loans, DateTime(2026, 11, 2));

      expect(history.encode(), 'loans=2026-11-02/2,zakat=2026-10-05/1');
      final back = OfferHistory.parse(history.encode());
      expect(back.encode(), history.encode());
      expect(back.dismissals[AppFeature.loans]!.count, 2);
    });

    test('leaves out what does not read', () {
      final history = OfferHistory.parse(
        'loans=2026-10-01/1,nothing=2026-10-01/1,zakat=oops/1,metals=2026-10-01/0,junk',
      );

      expect(history.encode(), 'loans=2026-10-01/1');
      expect(OfferHistory.parse(null).encode(), isEmpty);
    });

    test('lets an offer come again after 30 days, once', () {
      final first = const OfferHistory().dismissed(
        AppFeature.loans,
        DateTime(2026, 9, 11),
      );

      expect(first.mayOffer(AppFeature.loans, DateTime(2026, 10, 10)), isFalse);
      expect(first.mayOffer(AppFeature.loans, DateTime(2026, 10, 11)), isTrue);
      expect(first.mayOffer(AppFeature.zakat, DateTime(2026, 9, 12)), isTrue);

      final second = first.dismissed(AppFeature.loans, DateTime(2026, 10, 11));
      expect(second.mayOffer(AppFeature.loans, DateTime(2027, 6, 1)), isFalse);
    });

    test('knows the latest day', () {
      final history = const OfferHistory()
          .dismissed(AppFeature.loans, DateTime(2026, 10, 1))
          .dismissed(AppFeature.zakat, DateTime(2026, 10, 5));

      expect(history.lastDismissal, DateTime(2026, 10, 5));
      expect(const OfferHistory().lastDismissal, isNull);
    });
  });

  group('the offer Home makes', () {
    final dhar = [entry(note: 'dhar'), entry(note: 'baki dilam')];

    test('is the feature the entries suggest', () {
      expect(offer([...filler(), ...dhar]), AppFeature.loans);
    });

    test('waits until there are ten entries', () {
      expect(offer([...filler(6), ...dhar]), isNull);
      expect(offer([...filler(8), ...dhar]), AppFeature.loans);
    });

    test('reads only the last 120 days', () {
      final old = [
        for (final note in ['dhar', 'dhar'])
          entry(note: note, date: now.subtract(const Duration(days: 130))),
      ];

      expect(offer([...filler(), ...old]), isNull);
    });

    test('does not offer what is on', () {
      expect(offer([...filler(), ...dhar], on: {AppFeature.loans}), isNull);
    });

    test('does not offer what the person chose for, either way', () {
      expect(
        offer([
          ...filler(),
          ...dhar,
        ], overrides: const FeatureOverrides({AppFeature.loans: false})),
        isNull,
      );
      expect(
        offer([
          ...filler(),
          ...dhar,
        ], overrides: const FeatureOverrides({AppFeature.loans: true})),
        isNull,
      );
    });

    test('tries them in order: Loans before Recurring', () {
      final entries = [
        ...filler(),
        ...dhar,
        ...bill(150000, [0, 1, 2]),
      ];

      expect(offer(entries), AppFeature.loans);
      expect(offer(entries, on: {AppFeature.loans}), AppFeature.recurring);
    });

    test('waits 30 days after Not now, and a week for any other offer', () {
      final entries = [...filler(), ...dhar, entry(note: 'zakat')];
      final said = const OfferHistory().dismissed(
        AppFeature.loans,
        DateTime(2026, 10, 8),
      );

      // Loans waits for its 30 days; Zakat waits for the quiet week.
      expect(offer(entries, history: said), isNull);

      final longAgo = const OfferHistory().dismissed(
        AppFeature.loans,
        DateTime(2026, 10, 2),
      );
      expect(offer(entries, history: longAgo), AppFeature.zakat);
    });

    test('does not come back after two Not now', () {
      final twice = const OfferHistory()
          .dismissed(AppFeature.loans, DateTime(2026, 7, 1))
          .dismissed(AppFeature.loans, DateTime(2026, 8, 5));

      expect(offer([...filler(), ...dhar], history: twice), isNull);
    });
  });
}
