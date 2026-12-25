import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/settings_parts.dart';

/// How a new entry starts, the week and the budget.
class EntrySettings extends ConsumerWidget {
  const EntrySettings({super.key});

  Future<void> _chooseDefaultAccount(
    BuildContext context,
    WidgetRef ref,
    AppPreferences preferences,
  ) async {
    final accounts = await ref.read(accountsRepositoryProvider).getAccounts();
    if (!context.mounted) return;
    // A sheet returns null when dismissed, so "the one used last" needs a
    // value of its own.
    const lastUsed = -1;
    final chosen = await showModalBottomSheet<int>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  tr('New transactions start with'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              _AccountChoice(
                key: const ValueKey('default-account-last-used'),
                title: tr('The account used last'),
                selected: preferences.defaultAccountId == null,
                onTap: () => Navigator.of(context).pop(lastUsed),
              ),
              for (final account in accounts)
                _AccountChoice(
                  key: ValueKey('default-account-${account.id}'),
                  title: account.name,
                  selected: preferences.defaultAccountId == account.id,
                  onTap: () => Navigator.of(context).pop(account.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null) return;
    await changePreferences(
      ref,
      (p) => p.copyWith(
        defaultAccountId: () => chosen == lastUsed ? null : chosen,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    // What the mode offers: rows of a feature that is off are left out.
    final on = ref.watch(featuresProvider);
    final accounts = ref.watch(accountsProvider(false)).value ?? const [];
    Account? defaultAccount;
    for (final item in accounts) {
      if (item.account.id == preferences.defaultAccountId) {
        defaultAccount = item.account;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: tr('New transactions'),
          children: [
            ListTile(
              key: const ValueKey('default-account'),
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Account to start with')),
              subtitle: Text(
                defaultAccount?.name ?? tr('The account used last'),
                key: const ValueKey('default-account-value'),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _chooseDefaultAccount(context, ref, preferences),
            ),
            SettingsChoice<AmountEntry>(
              label: tr('Type the amount with'),
              hint: tr('You can switch any time while typing.'),
              keyPrefix: 'amount-entry',
              value: preferences.amountEntry,
              options: [
                (
                  value: AmountEntry.keyboard,
                  label: tr('Keyboard'),
                  icon: Icons.keyboard_alt_outlined,
                ),
                (
                  value: AmountEntry.calculator,
                  label: tr('Calculator'),
                  icon: Icons.calculate_outlined,
                ),
              ],
              onChanged: (value) =>
                  changePreferences(ref, (p) => p.copyWith(amountEntry: value)),
            ),
          ],
        ),
        SettingsSection(
          title: tr('Calendar'),
          children: [
            SettingsChoice<WeekStart>(
              label: tr('The week starts on'),
              hint: tr('Used for "this week" on Home.'),
              keyPrefix: 'week-start',
              value: preferences.weekStart,
              options: [
                (value: WeekStart.saturday, label: tr('Saturday'), icon: null),
                (value: WeekStart.sunday, label: tr('Sunday'), icon: null),
                (value: WeekStart.monday, label: tr('Monday'), icon: null),
              ],
              onChanged: (value) =>
                  changePreferences(ref, (p) => p.copyWith(weekStart: value)),
            ),
          ],
        ),
        if (on.contains(AppFeature.budgetExtras))
          SettingsSection(
            title: tr('Budget'),
            children: [
              SwitchListTile(
                key: const ValueKey('settings-rollover'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.redo),
                title: Text(tr('Carry over what is left')),
                subtitle: Text(
                  tr("Money you do not spend is added to next month's budget."),
                ),
                value: preferences.budgetRollover,
                onChanged: (value) => changePreferences(
                  ref,
                  (p) => p.copyWith(budgetRollover: value),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _AccountChoice extends StatelessWidget {
  const _AccountChoice({
    required this.title,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      trailing: selected
          ? Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.primary,
            )
          : null,
      onTap: onTap,
    );
  }
}
