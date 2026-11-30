/// How long the app may be away before it asks for the lock again.
const lockGrace = Duration(minutes: 1);

/// Whether coming back at [now], after leaving at [leftAt], needs the lock
/// again. A clock that was put back counts as long ago.
bool lockAgain(DateTime? leftAt, DateTime now) {
  if (leftAt == null) return false;
  final away = now.difference(leftAt);
  return away.isNegative || away >= lockGrace;
}
