import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/features/backup/data/drive_gateway.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/backup/presentation/drive_texts.dart';
import 'package:hishab/features/backup/presentation/providers/backup_providers.dart';

/// On Home, once, after the first entry: asks if the person wants a copy in
/// their own Google Drive, because the one in Downloads goes with a lost or
/// reset phone. "Turn on" opens Google's sign-in; "Not now" puts the question
/// away for good (the switch stays in Settings > Data).
class DriveAskCard extends ConsumerWidget {
  const DriveAskCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSecondaryContainer;
    return ArtCard(
      icon: Icons.cloud,
      key: const ValueKey('drive-ask-card'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.add_to_drive_outlined, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Keep your records safe'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr(
                          'A copy in your own Google Drive is still there if '
                          'the phone is lost or reset. Turn it on?',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                spacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(
                    key: const ValueKey('drive-ask-no'),
                    onPressed: () => _markAsked(ref),
                    child: Text(tr('Not now')),
                  ),
                  FilledButton(
                    key: const ValueKey('drive-ask-yes'),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => _turnOn(context, ref),
                    child: Text(tr('Turn on')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markAsked(WidgetRef ref) =>
      ref.read(appDatabaseProvider).settingsDao.put(driveAskedKey, 'true');

  /// Signs in and switches the backup on. A sign-in that is closed leaves the
  /// question as it was, so the person can try again.
  Future<void> _turnOn(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final service = ref.read(driveBackupServiceProvider);
    final now = ref.read(clockProvider)();
    try {
      await service.turnOn(now);
      await _markAsked(ref);
    } on DriveException catch (error) {
      final text = driveProblemText(error.problem, error.detail);
      if (text != null) messenger.showError(text);
    }
  }
}
