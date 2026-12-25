import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/about_settings.dart';
import 'package:hishab/features/settings/presentation/widgets/alert_settings.dart';
import 'package:hishab/features/settings/presentation/widgets/appearance_settings.dart';
import 'package:hishab/features/settings/presentation/widgets/data_settings.dart';
import 'package:hishab/features/settings/presentation/widgets/entry_settings.dart';
import 'package:hishab/features/settings/presentation/widgets/modes_page.dart';
import 'package:hishab/features/settings/presentation/widgets/privacy_settings.dart';

/// Language, look, and how new transactions and weeks start.
/// The pages Settings is split into, in the order of its menu.
enum SettingsPage {
  modes(Icons.tune, BadgeTone.teal),
  appearance(Icons.palette_outlined, BadgeTone.purple),
  entries(Icons.edit_note, BadgeTone.orange),
  privacy(Icons.lock_outline, BadgeTone.red),
  alerts(Icons.notifications_outlined, BadgeTone.gold),
  data(Icons.cloud_outlined, BadgeTone.blue),
  about(Icons.info_outline, BadgeTone.slate);

  const SettingsPage(this.icon, this.tone);

  final IconData icon;
  final BadgeTone tone;

  String get title => switch (this) {
    modes => tr('Modes'),
    appearance => tr('Appearance'),
    entries => tr('Entries and budget'),
    privacy => tr('Privacy'),
    alerts => tr('Alerts and fun'),
    data => tr('Data'),
    about => tr('About'),
  };

  /// What is found on the page, for the menu.
  String get hint => switch (this) {
    modes => tr('How much of the app you see'),
    appearance => tr('Language, theme, text size'),
    entries => tr('New entries, week start, budget'),
    privacy => tr('App lock, hidden amounts'),
    alerts => tr('Sounds, reminders, Fun mode'),
    data => tr('Backup, export, delete'),
    about => tr('Version, privacy policy, contact'),
  };
}

/// The menu of Settings, or one of its pages.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({this.page, super.key});

  /// Null for the menu.
  final SettingsPage? page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The names change with the language, which is chosen on one of the pages.
    ref.watch(preferencesProvider.select((p) => p.language));
    return Scaffold(
      appBar: AppBar(
        title: Text(page?.title ?? tr('Settings')),
        actions: const [HelpButton('settings')],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (page == null)
            for (final entry in SettingsPage.values) _PageRow(page: entry),
          ?switch (page) {
            null => null,
            SettingsPage.modes => const ModesPage(),
            SettingsPage.appearance => const AppearanceSettings(),
            SettingsPage.entries => const EntrySettings(),
            SettingsPage.privacy => const PrivacySettings(),
            SettingsPage.alerts => const AlertSettings(),
            SettingsPage.data => const DataSettings(),
            SettingsPage.about => const AboutSettings(),
          },
        ],
      ),
    );
  }
}

/// A row of the Settings menu.
class _PageRow extends StatelessWidget {
  const _PageRow({required this.page});

  final SettingsPage page;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: ValueKey('settings-${page.name}'),
        leading: IconBadge(page.icon, tone: page.tone),
        title: Text(page.title),
        subtitle: Text(page.hint),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(AppRoutes.settingsPage(page.name)),
      ),
    );
  }
}
