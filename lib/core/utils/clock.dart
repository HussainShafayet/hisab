import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/utils/dates.dart';

/// The current time. Read it as `ref.read(clockProvider)()`. Tests override it
/// with a fixed time so "today" and "this month" do not depend on the day the
/// tests are run.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today, at midnight. It changes only when a new day begins: the app makes it
/// again when it comes back to the front, and just after midnight.
final todayProvider = Provider<DateTime>(
  (ref) => dateOnly(ref.read(clockProvider)()),
);

/// For what is worked out from the date and shown: use [watchNow] in a provider
/// or a `build`, never [clockProvider] alone, which says nothing when the day
/// turns. A callback that only needs the time reads [clockProvider].
extension WatchNow on Ref {
  /// The time now, worked out again when a new day begins.
  DateTime watchNow() {
    watch(todayProvider);
    return read(clockProvider)();
  }
}

/// [WatchNow] for widgets.
extension WidgetWatchNow on WidgetRef {
  /// The time now; the widget is built again when a new day begins.
  DateTime watchNow() {
    watch(todayProvider);
    return read(clockProvider)();
  }
}
