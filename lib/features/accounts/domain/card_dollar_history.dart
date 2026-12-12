import 'dart:math' as math;

/// What an entry with dollars did to a credit card's dollars.
enum CardDollarKind {
  /// Dollars spent with the card (an expense).
  spent,

  /// Dollars refunded to the card (an income).
  refunded,

  /// Dollars a bill payment cleared (a transfer into the card).
  paid,
}

/// One entry of a credit card that has dollars.
class CardDollarEntry {
  const CardDollarEntry({
    required this.id,
    required this.date,
    required this.kind,
    required this.cents,
    required this.poisha,
  });

  final int id;
  final DateTime date;
  final CardDollarKind kind;

  /// The dollars, in US cents.
  final int cents;

  /// The taka written beside them, in poisha.
  final int poisha;
}

/// An entry with where the card's dollars stood after it.
class CardDollarStep {
  const CardDollarStep({
    required this.entry,
    required this.dueAfter,
    required this.extra,
  });

  final CardDollarEntry entry;

  /// The dollars still due after this entry, in cents, never below zero.
  final int dueAfter;

  /// How many dollars of a refund or payment were more than was due then, in
  /// cents (zero for anything else). They stay as a credit that later spending
  /// uses up, which is why the dollars due can be less than what was spent.
  final int extra;
}

/// The history of a card's dollars, oldest first, with the dollars due after
/// each entry. It is the same sum the card uses (spent less refunded less
/// cleared, never below zero), so the last step ends where the card does; the
/// steps show where a payment or refund went past what was due.
List<CardDollarStep> cardDollarSteps(List<CardDollarEntry> entries) {
  final steps = <CardDollarStep>[];
  // Spent less cleared: below zero means more was cleared than spent.
  var net = 0;
  for (final entry in entries) {
    final creditBefore = math.max(0, -net);
    net += entry.kind == CardDollarKind.spent ? entry.cents : -entry.cents;
    final creditAfter = math.max(0, -net);
    steps.add(
      CardDollarStep(
        entry: entry,
        dueAfter: math.max(0, net),
        extra: entry.kind == CardDollarKind.spent
            ? 0
            : creditAfter - creditBefore,
      ),
    );
  }
  return steps;
}
