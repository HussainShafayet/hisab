import 'dart:math' as math;

import 'package:hishab/core/utils/dates.dart';

/// How the dollars of a card start again (see `dollar-allowance.md`). Saved by
/// name, so a name must not change.
enum DollarReset {
  /// A credit card's dollar limit as a second credit line: the dollars owed
  /// are cleared by paying the bill. The behaviour of a dollar limit before
  /// allowances, and what a card with a dollar limit and no choice means.
  bill,

  /// One total that only goes down, such as a single endorsement.
  never,

  /// The allowance starts again on the day of the month it was endorsed.
  monthly,

  /// The allowance starts again on the day of the year it was endorsed.
  yearly;

  /// Whether a period (and so an endorsement date) belongs to this choice.
  bool get hasPeriod => this == monthly || this == yearly;

  /// Months in one period, for [monthly] and [yearly].
  int get months => this == yearly ? 12 : 1;

  static DollarReset? fromName(String? name) {
    for (final reset in values) {
      if (reset.name == name) return reset;
    }
    return null;
  }
}

/// The day [start] falls on, [months] months on (or back, when negative). In
/// a month that is too short it is the last day: an endorsement on the 31st
/// starts again on the 30th, or the 28th, and one on 29 February on the 28th.
DateTime _anniversary(DateTime start, int months) {
  final first = DateTime(start.year, start.month + months);
  return DateTime(
    first.year,
    first.month,
    math.min(start.day, daysInMonth(first)),
  );
}

/// One period of an allowance: `start <= date < end`.
class DollarPeriod {
  const DollarPeriod(this.start, this.end);

  final DateTime start;
  final DateTime end;

  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);

  @override
  bool operator ==(Object other) =>
      other is DollarPeriod && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// The period that holds [today], for an allowance that starts again every
/// [reset] on the day of [endorsedOn]. Periods go back before the first day as
/// well, so a day before it is in the period that ended on it.
///
/// [index] is how many periods [today] is after the first one: 0 for the
/// first period, negative before it.
({DollarPeriod period, int index}) dollarPeriodOf(
  DollarReset reset,
  DateTime endorsedOn,
  DateTime today,
) {
  assert(reset.hasPeriod, 'only monthly and yearly allowances have periods');
  final start = dateOnly(endorsedOn);
  final day = dateOnly(today);
  final step = reset.months;
  // A first guess from the months between, then moved a period either way
  // until [day] is inside it.
  var index = (((day.year - start.year) * 12 + day.month - start.month) / step)
      .floor();
  while (_anniversary(start, index * step).isAfter(day)) {
    index--;
  }
  while (!_anniversary(start, (index + 1) * step).isAfter(day)) {
    index++;
  }
  return (
    period: DollarPeriod(
      _anniversary(start, index * step),
      _anniversary(start, (index + 1) * step),
    ),
    index: index,
  );
}

/// A dollar entry that counts towards an allowance: dollars spent on the card
/// (an expense) or refunded to it (an income), in US cents.
class DollarEntry {
  const DollarEntry({
    required this.date,
    required this.cents,
    required this.isRefund,
  });

  final DateTime date;
  final int cents;
  final bool isRefund;
}

/// Where a card's dollar allowance stands.
class DollarAllowance {
  const DollarAllowance({
    required this.limit,
    required this.used,
    required this.reset,
    this.period,
  });

  /// What the bank endorsed, in US cents.
  final int limit;

  /// Dollars used in [period] (or ever, with [DollarReset.never]), in cents,
  /// never below zero.
  final int used;

  final DollarReset reset;

  /// The period that holds today. Null with [DollarReset.never].
  final DollarPeriod? period;

  /// Still free, in cents. Below zero when the allowance is passed.
  int get left => limit - used;

  bool get isOver => left < 0;

  /// How much is used, from 0 to 1 (1 when over).
  double get usage => limit <= 0 ? 0 : (used / limit).clamp(0.0, 1.0);

  /// More than four fifths is used, so a warning colour is due.
  bool get isNearlyUsed => !isOver && usage >= 0.8;

  /// Days until the allowance starts again, from [today]. Null without a
  /// period.
  int? daysUntilReset(DateTime today) {
    final p = period;
    return p == null ? null : daysBetween(dateOnly(today), p.end);
  }
}

/// The allowance of a card: [limit] dollars (cents), starting again as
/// [reset] says from [endorsedOn], and [usedBefore] dollars used before the
/// first period (in the first period only; always with [DollarReset.never]).
///
/// [entries] are the dollar expenses and refunds of the card. Entries outside
/// the period do not count. Null when [reset] is [DollarReset.bill]: such a
/// card is a credit line, not an allowance.
DollarAllowance? dollarAllowanceOf({
  required int limit,
  required DollarReset reset,
  required DateTime today,
  required Iterable<DollarEntry> entries,
  DateTime? endorsedOn,
  int usedBefore = 0,
}) {
  if (reset == DollarReset.bill) return null;
  DollarPeriod? period;
  var before = usedBefore;
  if (reset.hasPeriod) {
    final found = dollarPeriodOf(reset, endorsedOn ?? today, today);
    period = found.period;
    // What was used before the card was added belongs to the first period.
    if (found.index != 0) before = 0;
  }
  var used = before;
  for (final entry in entries) {
    if (period != null && !period.contains(entry.date)) continue;
    used += entry.isRefund ? -entry.cents : entry.cents;
  }
  return DollarAllowance(
    limit: limit,
    used: math.max(0, used),
    reset: reset,
    period: period,
  );
}
