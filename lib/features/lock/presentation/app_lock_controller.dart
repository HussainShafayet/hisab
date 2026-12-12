import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/features/lock/data/lock_gateway.dart';
import 'package:hishab/features/lock/domain/app_lock.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// Whether the app is locked right now. It starts locked when App lock is on.
/// Kept here, not in a widget, so it stays when the whole tree is built again
/// (a change of language).
final appLockedProvider = NotifierProvider<AppLockController, bool>(
  AppLockController.new,
);

class AppLockController extends Notifier<bool> {
  DateTime? _leftAt;
  bool _asking = false;

  @override
  bool build() => ref.read(preferencesProvider).appLock;

  /// The app went out of sight.
  void appLeft() {
    // The phone's lock screen itself takes the app out of sight. While the app
    // is open (an ask from inside it) the time away still counts.
    if (_asking && state) return;
    _leftAt ??= ref.read(clockProvider)();
  }

  /// The app is in sight again: locks after a while away, and asks.
  Future<void> appReturned() async {
    final left = _leftAt;
    _leftAt = null;
    if (left == null) return;
    if (!state &&
        ref.read(preferencesProvider).appLock &&
        lockAgain(left, ref.read(clockProvider)())) {
      state = true;
    }
    await unlock();
  }

  /// Asks for the phone's lock and opens the app when it is passed. A phone
  /// that has no screen lock (any more) has nothing to ask for, so it opens.
  Future<void> unlock() async {
    if (!state) return;
    if (await ask(tr('Unlock Taka Gelo Koi'))) state = false;
  }

  /// Asks for the phone's lock. True when it was passed, or the phone has none
  /// to ask for. False while an earlier ask is still open.
  Future<bool> ask(String title) async {
    if (_asking) return false;
    _asking = true;
    try {
      final gateway = ref.read(lockGatewayProvider);
      return !await gateway.isAvailable() || await gateway.authenticate(title);
    } finally {
      _asking = false;
    }
  }

  /// App lock was switched off.
  void open() => state = false;
}
