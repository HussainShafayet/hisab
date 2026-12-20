import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/accounts/domain/card_dollar_history.dart';

int id = 0;

CardDollarEntry entry(CardDollarKind kind, int cents, [int day = 1]) =>
    CardDollarEntry(
      id: ++id,
      date: DateTime(2026, 10, day),
      kind: kind,
      cents: cents,
      poisha: cents * 120,
    );

void main() {
  const spent = CardDollarKind.spent;
  const paid = CardDollarKind.paid;
  const refunded = CardDollarKind.refunded;

  test('no entries, no steps', () {
    expect(cardDollarSteps(const []), isEmpty);
  });

  test('spending adds up and a payment clears it', () {
    final steps = cardDollarSteps([
      entry(spent, 2500, 1),
      entry(spent, 1000, 2),
      entry(paid, 3500, 3),
    ]);

    expect(steps.map((s) => s.dueAfter), [2500, 3500, 0]);
    expect(steps.map((s) => s.extra), [0, 0, 0]);
  });

  test('a refund lowers what is due', () {
    final steps = cardDollarSteps([
      entry(spent, 2500, 1),
      entry(refunded, 1000, 2),
    ]);

    expect(steps.last.dueAfter, 1500);
    expect(steps.last.extra, 0);
  });

  test('a payment of more than was due is marked, and counts for later', () {
    // The case of a card showing $7.45 due after $25 was spent: an earlier
    // payment had cleared $17.55 that was never spent.
    final steps = cardDollarSteps([
      entry(paid, 1755, 1),
      entry(spent, 2500, 10),
    ]);

    expect(steps[0].dueAfter, 0);
    expect(steps[0].extra, 1755);
    expect(steps[1].dueAfter, 745);
    expect(steps[1].extra, 0);
  });

  test('only the part past what was due is the extra', () {
    final steps = cardDollarSteps([
      entry(spent, 1000, 1),
      entry(paid, 1500, 2),
      entry(paid, 200, 3),
    ]);

    expect(steps[1].dueAfter, 0);
    expect(steps[1].extra, 500);
    // The next payment is all extra.
    expect(steps[2].extra, 200);
  });

  test('the last step ends where the card does', () {
    final entries = [
      entry(spent, 2500, 1),
      entry(paid, 1000, 2),
      entry(refunded, 3000, 3),
      entry(spent, 1200, 4),
    ];
    var net = 0;
    for (final e in entries) {
      net += e.kind == spent ? e.cents : -e.cents;
    }

    expect(cardDollarSteps(entries).last.dueAfter, net < 0 ? 0 : net);
  });

  test('the bank figure takes over where the card was matched', () {
    final steps = cardDollarSteps(
      [entry(paid, 1755, 1), entry(spent, 2500, 2), entry(spent, 1000, 6)],
      match: (due: 2500, at: DateTime(2026, 10, 4)),
    );

    expect([for (final s in steps) s.dueAfter], [0, 745, 2500, 3500]);
    expect(steps[2].entry.kind, CardDollarKind.matched);
    expect(steps[2].entry.cents, 2500);
  });

  test('a match after every entry, or with none, is the last step', () {
    final match = (due: 900, at: DateTime(2026, 10, 4));

    final after = cardDollarSteps([entry(spent, 2500, 2)], match: match);
    expect(after.last.entry.kind, CardDollarKind.matched);
    expect(after.last.dueAfter, 900);
    expect(cardDollarSteps(const [], match: match).single.dueAfter, 900);
  });
}
