import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hishab/core/app_info.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/features/settings/domain/privacy_policy.dart';
import 'package:intl/intl.dart';

/// Puts [feedbackUrl] on the clipboard and says so. The app opens no web page
/// itself.
Future<void> copyFeedbackLink(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(const ClipboardData(text: feedbackUrl));
  messenger.showMessage(tr('Link copied.'));
}

/// What the app does with the person's information (Settings > About).
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Privacy policy'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              tr('Last updated: {date}', {
                'date': localizeDigits(
                  DateFormat('d MMMM yyyy').format(privacyPolicyDate),
                ),
              }),
              style: theme.textTheme.bodySmall,
            ),
            for (final section in privacyPolicy()) ...[
              const SizedBox(height: 16),
              Text(section.title, style: theme.textTheme.titleMedium),
              for (final paragraph in section.paragraphs)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(paragraph),
                ),
            ],
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const ValueKey('policy-copy-link'),
                onPressed: () => copyFeedbackLink(context),
                icon: const Icon(Icons.copy, size: 18),
                label: Text(tr('Copy link')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
