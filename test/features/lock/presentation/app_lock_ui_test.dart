import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/lock/data/lock_gateway.dart';
import 'package:hishab/features/settings/data/settings_repository.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

import '../../../helpers/fake_lock_gateway.dart';
import '../../../helpers/pump_app.dart';

final _lockScreen = find.byKey(const ValueKey('lock-screen'));

/// The app with App lock already on, as `main()` starts it.
Future<void> pumpLocked(
  WidgetTester tester,
  AppDatabase db,
  FakeLockGateway lock, {
  DateTime Function()? clock,
}) async {
  await SettingsRepository(db).update((p) => p.copyWith(appLock: true));
  await pumpAppWithDatabase(
    tester,
    db,
    clock: clock,
    overrides: [
      lockGatewayProvider.overrideWithValue(lock),
      initialPreferencesProvider.overrideWithValue(
        const AppPreferences(appLock: true),
      ),
    ],
  );
}

/// Leaves the app and comes back, the way the phone reports it.
Future<void> leaveAndReturn(WidgetTester tester, void Function() away) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  away();
  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

Future<bool> saved(AppDatabase db) async =>
    (await SettingsRepository(db).load()).appLock;

void main() {
  group('App lock', () {
    testWithDatabase('stays closed until the phone lock is passed', (
      tester,
      db,
    ) async {
      final lock = FakeLockGateway(passes: false);
      await pumpLocked(tester, db, lock);

      expect(_lockScreen, findsOneWidget);
      expect(find.text('Total balance'), findsNothing);
      expect(lock.asked, 1);
      expect(lock.secure, isTrue);

      lock.passes = true;
      await tester.tap(find.byKey(const ValueKey('unlock')));
      await tester.pumpAndSettle();

      expect(_lockScreen, findsNothing);
      expect(find.text('Total balance'), findsOneWidget);
    });

    testWithDatabase('asks again after a minute away, not sooner', (
      tester,
      db,
    ) async {
      var now = testNow;
      final lock = FakeLockGateway();
      await pumpLocked(tester, db, lock, clock: () => now);
      expect(lock.asked, 1);

      await leaveAndReturn(tester, () {
        now = now.add(const Duration(seconds: 30));
      });
      expect(lock.asked, 1);

      lock.passes = false;
      await leaveAndReturn(tester, () {
        now = now.add(const Duration(minutes: 2));
      });
      expect(lock.asked, 2);
      expect(_lockScreen, findsOneWidget);
    });

    testWithDatabase('opens on a phone without a screen lock', (
      tester,
      db,
    ) async {
      final lock = FakeLockGateway(available: false, passes: false);
      await pumpLocked(tester, db, lock);

      expect(_lockScreen, findsNothing);
      expect(lock.asked, 0);
    });
  });

  group('Settings: App lock', () {
    Future<void> open(
      WidgetTester tester,
      AppDatabase db,
      FakeLockGateway lock,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(
        tester,
        db,
        overrides: [lockGatewayProvider.overrideWithValue(lock)],
      );
      await openFromMore(tester, 'Settings');
      await openSettingsPage(tester, 'privacy');
    }

    Future<void> flip(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('app-lock')));
      await tester.pumpAndSettle();
    }

    testWithDatabase('goes on and off after the phone lock, without locking', (
      tester,
      db,
    ) async {
      final lock = FakeLockGateway();
      await open(tester, db, lock);

      await flip(tester);
      expect(await saved(db), isTrue);
      expect(lock.secure, isTrue);
      expect(_lockScreen, findsNothing);

      await flip(tester);
      expect(await saved(db), isFalse);
      expect(lock.secure, isFalse);
      expect(lock.asked, 2);
    });

    testWithDatabase('stays off when the lock is not passed', (
      tester,
      db,
    ) async {
      await open(tester, db, FakeLockGateway(passes: false));

      await flip(tester);

      expect(await saved(db), isFalse);
    });

    testWithDatabase('says to set a screen lock first', (tester, db) async {
      await open(tester, db, FakeLockGateway(available: false));

      await flip(tester);

      expect(await saved(db), isFalse);
      expect(
        find.text('Set a screen lock on your phone first.'),
        findsOneWidget,
      );
    });
  });
}
