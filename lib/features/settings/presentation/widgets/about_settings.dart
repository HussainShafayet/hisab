import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/app_info.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/net/open_link.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:hishab/features/settings/presentation/widgets/settings_parts.dart';

/// The version, the policy, contact and licenses.
class AboutSettings extends ConsumerWidget {
  const AboutSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return SettingsSection(
      title: tr('About'),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.info_outline),
          title: Text(tr('Taka Gelo Koi')),
          subtitle: Text(
            tr('Version {version}', {'version': appVersion}),
            key: const ValueKey('app-version'),
          ),
        ),
        ListTile(
          key: const ValueKey('whats-new'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.new_releases_outlined),
          title: Text(tr("What's new")),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.whatsNew),
        ),
        ListTile(
          key: const ValueKey('privacy-policy'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.privacy_tip_outlined),
          title: Text(tr('Privacy policy')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => const PrivacyPolicyScreen(),
            ),
          ),
        ),
        ListTile(
          key: const ValueKey('feedback'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.mail_outline),
          title: Text(tr('Contact and feedback')),
          subtitle: const Text(supportEmail),
          trailing: IconButton(
            key: const ValueKey('feedback-copy'),
            tooltip: tr('Copy the address'),
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () => copySupportEmail(context),
          ),
          onTap: () => writeToSupport(context),
        ),
        ListTile(
          key: const ValueKey('licenses'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.description_outlined),
          title: Text(tr('Open-source licenses')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showLicensePage(
            context: context,
            applicationName: tr('Taka Gelo Koi'),
            applicationVersion: appVersion,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            tr(
              'Taka Gelo Koi works without the internet. Your data stays on '
              'this phone, and goes to your own Google Drive only if you '
              'turn the Drive backup on. Keep a backup somewhere safe.',
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
