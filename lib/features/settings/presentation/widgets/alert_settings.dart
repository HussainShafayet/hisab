import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/notifications/reminder_scheduler.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/settings_parts.dart';

/// Fun mode, alerts and the daily reminder.
class AlertSettings extends ConsumerWidget {
  const AlertSettings({super.key});

  /// Switches an alert on or off. Switching one on asks the phone to allow
  /// notifications first (Android 13 and later ask at run time).
  Future<void> _setAlert(
    WidgetRef ref,
    bool on,
    AppPreferences Function(AppPreferences current, bool on) change,
  ) async {
    if (on) await ref.read(reminderSchedulerProvider).requestPermission();
    await changePreferences(ref, (p) => change(p, on));
  }

  Future<void> _chooseReminderTime(
    BuildContext context,
    WidgetRef ref,
    AppPreferences preferences,
  ) async {
    final minutes = preferences.dailyReminderMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (picked == null) return;
    await changePreferences(
      ref,
      (p) => p.copyWith(dailyReminderMinutes: picked.hour * 60 + picked.minute),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    // What the mode offers: rows of a feature that is off are left out.
    final on = ref.watch(featuresProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: tr('Fun'),
          children: [
            SwitchListTile(
              key: const ValueKey('fun-mode'),
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.celebration_outlined),
              title: Text(tr('Fun mode')),
              subtitle: Text(
                tr(
                  'Takka the coin, little jokes and a bit of confetti. '
                  'Turn it off for a plain app.',
                ),
              ),
              value: preferences.funMode,
              onChanged: (value) =>
                  changePreferences(ref, (p) => p.copyWith(funMode: value)),
            ),
          ],
        ),
        SettingsSection(
          title: tr('Alerts'),
          children: [
            SwitchListTile(
              key: const ValueKey('fun-sounds'),
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.music_note_outlined),
              title: Text(tr('Funny alert sounds')),
              subtitle: Text(
                tr(
                  'Each alert plays its own silly sound. Off uses your '
                  "phone's usual one.",
                ),
              ),
              value: preferences.funSounds,
              onChanged: (value) =>
                  changePreferences(ref, (p) => p.copyWith(funSounds: value)),
            ),
            if (on.contains(AppFeature.reminders))
              ListTile(
                key: const ValueKey('alert-sounds'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune),
                title: Text(tr('Alert sounds')),
                subtitle: Text(
                  tr('Choose the sound of each alert, and hear it.'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.alertSounds),
              ),
            SwitchListTile(
              key: const ValueKey('budget-alerts'),
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.speed_outlined),
              title: Text(tr('Budget alerts')),
              subtitle: Text(
                tr(
                  "A word when this month's budget is nearly used up or "
                  'crossed.',
                ),
              ),
              value: preferences.budgetAlerts,
              onChanged: (value) => _setAlert(
                ref,
                value,
                (p, on) => p.copyWith(budgetAlerts: on),
              ),
            ),
            if (on.contains(AppFeature.insights))
              SwitchListTile(
                key: const ValueKey('habit-alerts'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.repeat),
                title: Text(tr('Habit alerts')),
                subtitle: Text(
                  tr(
                    'When the same kind of spending keeps coming back, like '
                    'the fifth rickshaw this week.',
                  ),
                ),
                value: preferences.habitAlerts,
                onChanged: (value) => _setAlert(
                  ref,
                  value,
                  (p, on) => p.copyWith(habitAlerts: on),
                ),
              ),
            if (on.contains(AppFeature.wrapped))
              SwitchListTile(
                key: const ValueKey('wrapped-alert'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.auto_awesome_outlined),
                title: Text(tr('Month wrapped alert')),
                subtitle: Text(
                  tr("A nudge when your month's wrapped is ready."),
                ),
                value: preferences.wrappedAlert,
                onChanged: (value) => _setAlert(
                  ref,
                  value,
                  (p, on) => p.copyWith(wrappedAlert: on),
                ),
              ),
            if (on.contains(AppFeature.balanceAudit))
              SwitchListTile(
                key: const ValueKey('count-reminder'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.fact_check_outlined),
                title: Text(tr('Weekly count reminder')),
                subtitle: Text(
                  tr('On Fridays, to count your money and check it.'),
                ),
                value: preferences.countReminder,
                onChanged: (value) => _setAlert(
                  ref,
                  value,
                  (p, on) => p.copyWith(countReminder: on),
                ),
              ),
            if (on.contains(AppFeature.reminders))
              SwitchListTile(
                key: const ValueKey('daily-reminder'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.edit_notifications_outlined),
                title: Text(tr('Daily reminder')),
                subtitle: Text(
                  tr(
                    "An evening nudge to write the day's entries, only on "
                    'days you have not.',
                  ),
                ),
                value: preferences.dailyReminder,
                onChanged: (value) => _setAlert(
                  ref,
                  value,
                  (p, on) => p.copyWith(dailyReminder: on),
                ),
              ),
            if (preferences.dailyReminder && on.contains(AppFeature.reminders))
              ListTile(
                key: const ValueKey('daily-reminder-time'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: Text(tr('Reminder time')),
                subtitle: Text(
                  TimeOfDay(
                    hour: preferences.dailyReminderMinutes ~/ 60,
                    minute: preferences.dailyReminderMinutes % 60,
                  ).format(context),
                ),
                onTap: () => _chooseReminderTime(context, ref, preferences),
              ),
          ],
        ),
      ],
    );
  }
}
