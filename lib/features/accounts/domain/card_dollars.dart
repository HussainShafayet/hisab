import 'dart:math' as math;

/// What the bank said was due in dollars on a card, in US cents, and when.
typedef DollarMatch = ({int due, DateTime at});

/// The dollars on one credit card, in US cents. Dollar spending is recorded
/// as taka (what the bank charges) with the dollars beside it, so the card's
/// balance stays in taka and this only adds the dollar view.
class CardDollars {
  const CardDollars({
    this.spent = 0,
    this.refunded = 0,
    this.settled = 0,
    this.spentThisMonth = 0,
    this.lastRate,
    this.match,
    this.sinceMatch = 0,
  });

  /// A card with no dollar entries.
  static const none = CardDollars();

  /// Everything spent in dollars on the card.
  final int spent;

  /// Dollar spending that was refunded.
  final int refunded;

  /// Dollar spending cleared by bill payments.
  final int settled;

  /// Spent in dollars in the month being shown.
  final int spentThisMonth;

  /// Taka per dollar on the latest dollar expense, or null when the card has
  /// none. Used to turn a dollar amount into a rough taka amount.
  final double? lastRate;

  /// The last time the card was matched with the bank, or null.
  final DollarMatch? match;

  /// Spent less refunded and cleared, in the entries dated after [match].
  final int sinceMatch;

  /// Dollars still to pay, never below zero: what was spent less what was
  /// refunded or cleared, or, on a matched card, the bank's figure and what
  /// happened after it.
  int get due {
    final bank = match;
    return math.max(
      0,
      bank == null ? spent - refunded - settled : bank.due + sinceMatch,
    );
  }

  /// Whether the card has any dollar entry, or was matched with the bank.
  bool get isUsed => spent > 0 || refunded > 0 || settled > 0 || match != null;

  /// A rough taka value of [cents] at the latest rate, in poisha, or null when
  /// there is no rate yet.
  int? toPoisha(int cents) {
    final rate = lastRate;
    return rate == null ? null : (cents * rate).round();
  }
}
