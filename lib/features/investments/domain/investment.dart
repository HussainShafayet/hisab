import 'dart:math' as math;

/// What a line of an investment is.
enum InvestmentEntryKind {
  /// Money put into the business. It leaves the account, but it is not an
  /// expense: the money is still yours, in the business.
  putIn,

  /// Profit received. It counts as income.
  profit,

  /// Part of the money put in, taken back. Not income: it was yours already.
  takeBack,

  /// A part of a profit that is someone else's, paid to them. It leaves the
  /// account but is not an expense, and that part is no longer your income.
  profitShare,

  /// Someone else's money that is part of this investment. Not your own money,
  /// and not income when it comes into an account.
  othersIn,

  /// Someone else's money handed back to them. Not an expense.
  othersBack,
}

/// Money put into a business or another venture, in poisha.
class Investment {
  const Investment({
    required this.id,
    required this.name,
    required this.note,
    required this.startedOn,
    required this.isClosed,
    this.currentValue,
  });

  final int id;
  final String name;
  final String note;
  final DateTime startedOn;

  /// A closed investment is over: what was not taken back is lost.
  final bool isClosed;

  /// What the money still in it is worth now, as the person last set it. Null
  /// means not set: the money is assumed to be worth what it cost.
  final int? currentValue;
}

/// One line of an investment: money put in, profit received, money taken
/// back, a share of a profit paid to someone else, or someone else's money
/// marked or handed back. For the last two the [note] is the person's name.
class InvestmentEntry {
  const InvestmentEntry({
    required this.id,
    required this.investmentId,
    required this.kind,
    required this.amount,
    required this.date,
    required this.note,
    this.accountId,
    this.sourceEntryId,
  });

  final int id;
  final int investmentId;
  final InvestmentEntryKind kind;

  /// In poisha, above zero.
  final int amount;
  final DateTime date;
  final String note;

  /// The account the money moved through, if it was recorded.
  final int? accountId;

  /// For a [InvestmentEntryKind.profitShare], the profit line it came out of.
  final int? sourceEntryId;
}

/// How much of [person]'s money is still to be given back, in poisha.
typedef OthersMoney = ({String person, int held});

/// How names are matched: spaces at the ends and capitals do not matter.
String personKey(String name) => name.trim().toLowerCase();

/// Whose money [entries] still hold, one line for each person with something
/// left, in the order they are first met.
List<OthersMoney> othersMoney(Iterable<InvestmentEntry> entries) {
  final names = <String, String>{};
  final held = <String, int>{};
  for (final entry in entries) {
    final sign = switch (entry.kind) {
      InvestmentEntryKind.othersIn => 1,
      InvestmentEntryKind.othersBack => -1,
      _ => 0,
    };
    if (sign == 0) continue;
    final key = personKey(entry.note);
    names.putIfAbsent(key, () => entry.note.trim());
    held[key] = (held[key] ?? 0) + sign * entry.amount;
  }
  return [
    for (final MapEntry(:key, :value) in names.entries)
      if (held[key]! > 0) (person: value, held: held[key]!),
  ];
}

/// A profit line with [left] poisha of it not yet paid to someone else.
typedef ShareableProfit = ({InvestmentEntry entry, int left});

/// The profit lines of [entries] that can still be shared, in the same order.
List<ShareableProfit> shareableProfits(Iterable<InvestmentEntry> entries) {
  final shared = <int, int>{};
  for (final entry in entries) {
    final source = entry.sourceEntryId;
    if (entry.kind != InvestmentEntryKind.profitShare || source == null) {
      continue;
    }
    shared[source] = (shared[source] ?? 0) + entry.amount;
  }
  return [
    for (final entry in entries)
      if (entry.kind == InvestmentEntryKind.profit &&
          entry.amount > (shared[entry.id] ?? 0))
        (entry: entry, left: entry.amount - (shared[entry.id] ?? 0)),
  ];
}

/// An investment with its sums, and how it is doing.
class InvestmentItem {
  const InvestmentItem({
    required this.investment,
    this.putIn = 0,
    this.profit = 0,
    this.takenBack = 0,
    this.shared = 0,
    this.othersIn = 0,
    this.othersBack = 0,
  });

  final Investment investment;

  /// All the money put in.
  final int putIn;

  /// All the profit received.
  final int profit;

  /// All the money taken back.
  final int takenBack;

  /// The profit paid to someone else.
  final int shared;

  /// The profit that is yours: received, less what was paid to others.
  int get ownProfit => profit - shared;

  /// All the money of others ever marked in it.
  final int othersIn;

  /// All of it handed back.
  final int othersBack;

  /// The money of others still to be given back.
  int get othersHeld => math.max(0, othersIn - othersBack);

  /// The part of [othersHeld] that is still inside: the rest was taken out of
  /// the investment and is waiting to be handed back.
  int get _othersInside => math.min(othersHeld, stillIn);

  /// The part of [othersIn] that is no longer inside.
  int get _othersOut => othersIn - _othersInside;

  /// The money of yours put in. Handing back more than was taken out of the
  /// investment makes that part of it yours.
  int get ownPutIn =>
      math.max(0, putIn - othersIn + math.max(0, _othersOut - takenBack));

  /// The money of yours taken back.
  int get ownTakenBack => math.max(0, takenBack - _othersOut);

  /// The money of yours still in it, at cost.
  int get ownStillIn => stillIn - _othersInside;

  /// What your part is worth: others' money counts as what they gave, so a
  /// gain or a loss of the whole is yours.
  int get ownValue => investment.isClosed ? 0 : value - _othersInside;

  /// How much more can be marked as someone else's money.
  int get unmarked => math.max(0, stillIn - othersHeld);

  /// The money still in it, at cost: put in, less taken back. Never below zero.
  int get stillIn => putIn > takenBack ? putIn - takenBack : 0;

  /// What the money still in it is worth: nothing once it is closed, else what
  /// the person set, else its cost.
  int get value => investment.isClosed ? 0 : investment.currentValue ?? stillIn;

  /// What it has made for you so far: everything received that is yours and
  /// everything still held, less everything put in. Below zero is a loss.
  int get totalReturn => ownProfit + takenBack + value - putIn;

  /// The return as a whole percent of the money of yours put in, rounded half
  /// away from zero. Null when you put nothing in.
  int? get roiPercent {
    if (ownPutIn <= 0) return null;
    final scaled = totalReturn * 100;
    final half = ownPutIn ~/ 2;
    return scaled >= 0
        ? (scaled + half) ~/ ownPutIn
        : -((-scaled + half) ~/ ownPutIn);
  }

  InvestmentStanding get standing => totalReturn > 0
      ? InvestmentStanding.gain
      : totalReturn < 0
      ? InvestmentStanding.loss
      : InvestmentStanding.even;

  /// How much more can be taken back as money put in: the rest is profit.
  int get canTakeBack => stillIn;
}

enum InvestmentStanding { gain, loss, even }

/// All investments added up, for the screen's summary and Home. The money put
/// in, still in and its worth are yours: others' money is left out.
class InvestmentTotals {
  const InvestmentTotals({
    this.putIn = 0,
    this.stillIn = 0,
    this.profit = 0,
    this.shared = 0,
    this.value = 0,
    this.totalReturn = 0,
  });

  /// Money put in over all of them.
  final int putIn;

  /// Money still in them, at cost.
  final int stillIn;
  final int profit;

  /// The profit paid to others.
  final int shared;

  /// What the money still in them is worth.
  final int value;
  final int totalReturn;

  int? get roiPercent {
    if (putIn <= 0) return null;
    final scaled = totalReturn * 100;
    final half = putIn ~/ 2;
    return scaled >= 0
        ? (scaled + half) ~/ putIn
        : -((-scaled + half) ~/ putIn);
  }
}

InvestmentTotals investmentTotals(Iterable<InvestmentItem> items) {
  var putIn = 0;
  var stillIn = 0;
  var profit = 0;
  var shared = 0;
  var value = 0;
  var totalReturn = 0;
  for (final item in items) {
    putIn += item.ownPutIn;
    stillIn += item.investment.isClosed ? 0 : item.ownStillIn;
    profit += item.profit;
    shared += item.shared;
    value += item.ownValue;
    totalReturn += item.totalReturn;
  }
  return InvestmentTotals(
    putIn: putIn,
    stillIn: stillIn,
    profit: profit,
    shared: shared,
    value: value,
    totalReturn: totalReturn,
  );
}
