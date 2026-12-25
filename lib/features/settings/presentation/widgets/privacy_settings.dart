import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/features/lock/data/lock_gateway.dart';
import 'package:hishab/features/lock/presentation/app_lock_controller.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/settings_parts.dart';

/// App lock and what is covered.
class PrivacySettings extends ConsumerWidget {
  const PrivacySettings({super.key});

  /// Switches App lock. The phone's lock is asked for both ways, so it works
  /// before it is relied on and only its owner switches it off.
  Future<void> _setAppLock(BuildContext context, WidgetRef ref, bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    final gateway = ref.read(lockGatewayProvider);
    final repository = ref.read(settingsRepositoryProvider);
    if (await gateway.isAvailable()) {
      if (!await gateway.authenticate(tr('Unlock Taka Gelo Koi'))) return;
    } else if (on) {
      messenger.showMessage(tr('Set a screen lock on your phone first.'));
      return;
    }
    await repository.update((p) => p.copyWith(appLock: on));
  }

  /// Switches Hide income. Switching it off asks for the phone's lock first
  /// when the person wants to be asked.
  Future<void> _setHideIncome(WidgetRef ref, bool on) async {
    final repository = ref.read(settingsRepositoryProvider);
    if (!on && !await ref.read(incomeRevealProvider.notifier).allowed()) return;
    await repository.update(
      (p) => p.copyWith(hideIncome: on, incomeLock: on && p.incomeLock),
    );
  }

  /// Switches the lock in front of hidden income, asked for both ways.
  Future<void> _setIncomeLock(
    BuildContext context,
    WidgetRef ref,
    bool on,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final gateway = ref.read(lockGatewayProvider);
    final repository = ref.read(settingsRepositoryProvider);
    final lock = ref.read(appLockedProvider.notifier);
    if (on && !await gateway.isAvailable()) {
      messenger.showMessage(tr('Set a screen lock on your phone first.'));
      return;
    }
    if (!await lock.ask(tr('Unlock Taka Gelo Koi'))) return;
    await repository.update(
      (p) => p.copyWith(incomeLock: on, hideIncome: true),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);

    return SettingsSection(
      title: tr('Privacy'),
      children: [
        SwitchListTile(
          key: const ValueKey('app-lock'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.fingerprint),
          title: Text(tr('App lock')),
          subtitle: Text(
            tr(
              "Opens with your phone's lock. Hidden in recent apps, no screenshots.",
            ),
          ),
          value: preferences.appLock,
          onChanged: (value) => _setAppLock(context, ref, value),
        ),
        SwitchListTile(
          key: const ValueKey('hide-balances'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.visibility_off_outlined),
          title: Text(tr('Hide balances')),
          subtitle: Text(
            tr('Dots instead of balances. The eye on Home does the same.'),
          ),
          value: preferences.hideBalances,
          onChanged: (value) =>
              changePreferences(ref, (p) => p.copyWith(hideBalances: value)),
        ),
        SwitchListTile(
          key: const ValueKey('hide-income'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.lock_outline),
          title: Text(tr('Hide income')),
          subtitle: Text(
            tr(
              'Dots and a spending bar instead of your income. Tap the dots to peek.',
            ),
          ),
          value: preferences.incomeCovered,
          onChanged: (value) => _setHideIncome(ref, value),
        ),
        if (preferences.incomeCovered)
          SwitchListTile(
            key: const ValueKey('income-lock'),
            contentPadding: const EdgeInsets.only(left: 40),
            title: Text(tr('Ask for phone lock to show income')),
            subtitle: Text(
              tr(
                'Your fingerprint, face or PIN is asked before income '
                'is shown.',
              ),
            ),
            value: preferences.incomeLock,
            onChanged: (value) => _setIncomeLock(context, ref, value),
          ),
      ],
    );
  }
}
