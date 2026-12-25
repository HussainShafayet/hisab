/// What all counted accounts held together at the end of a month (or now, for
/// the month that is still going), in poisha.
class BalancePoint {
  const BalancePoint({required this.month, required this.balance});

  /// The first day of the month.
  final DateTime month;
  final int balance;
}
