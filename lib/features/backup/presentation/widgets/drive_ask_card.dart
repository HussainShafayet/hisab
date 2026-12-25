import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/features/backup/data/drive_gateway.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/backup/presentation/drive_texts.dart';
import 'package:hishab/features/backup/presentation/providers/backup_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/offer_card.dart';

/// On Home, once, after the first entry: asks if the person wants a copy in
/// their own Google Drive, because the one in Downloads goes with a lost or
/// reset phone. "Turn on" opens Google's sign-in; "Not now" puts the question
/// away for good (the switch stays in Settings > Data).
class DriveAskCard extends ConsumerWidget {
  const DriveAskCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OfferCard(
      key: const ValueKey('drive-ask-card'),
      icon: Icons.cloud,
      titleIcon: Icons.add_to_drive_outlined,
      title: tr('Keep your records safe'),
      body: tr(
        'A copy in your own Google Drive is still there if '
        'the phone is lost or reset. Turn it on?',
      ),
      noLabel: tr('Not now'),
      yesLabel: tr('Turn on'),
      noKey: const ValueKey('drive-ask-no'),
      yesKey: const ValueKey('drive-ask-yes'),
      onNo: () => _markAsked(ref),
      onYes: () => _turnOn(context, ref),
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
