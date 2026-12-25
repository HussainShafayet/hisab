import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/features/backup/data/auto_backup_gateway.dart';
import 'package:hishab/features/backup/data/auto_backup_service.dart';
import 'package:hishab/features/backup/data/drive_backup_service.dart';
import 'package:hishab/features/backup/data/drive_gateway.dart';
import 'package:hishab/features/backup/presentation/drive_texts.dart';
import 'package:hishab/features/backup/presentation/providers/backup_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/settings_parts.dart';
import 'package:intl/intl.dart';

/// Backups, and deleting everything.
class DataSettings extends ConsumerWidget {
  const DataSettings({super.key});

  /// Asks twice-over clearly, then empties the app like a new install.
  Future<void> _eraseAll(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete all data?')),
        content: Text(
          tr(
            'Every account, entry, budget, loan, goal and setting on this '
            'phone is deleted, and the app starts empty, like a new install. '
            'This cannot be undone. Export a backup first if you may want '
            'anything back.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            key: const ValueKey('confirm-erase'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete everything')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(backupRepositoryProvider).eraseEverything();
      if (context.mounted) context.go(AppRoutes.home);
      messenger.showMessage(tr('All data deleted.'));
    } on Object catch (error) {
      messenger.showError(describeError(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    final theme = Theme.of(context);

    return SettingsSection(
      title: tr('Data'),
      children: [
        SwitchListTile(
          key: const ValueKey('auto-backup'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.cloud_sync_outlined),
          title: Text(tr('Automatic backup')),
          subtitle: _AutoBackupNote(
            status: ref.watch(autoBackupStatusProvider).value,
          ),
          value: preferences.autoBackup,
          onChanged: (value) =>
              changePreferences(ref, (p) => p.copyWith(autoBackup: value)),
        ),
        SwitchListTile(
          key: const ValueKey('drive-backup'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.add_to_drive_outlined),
          title: Text(tr('Back up to Google Drive')),
          subtitle: _DriveBackupNote(
            status: ref.watch(driveBackupStatusProvider).value,
          ),
          value: ref.watch(driveBackupStatusProvider).value?.enabled ?? false,
          onChanged: (value) => _toggleDrive(context, ref, value),
        ),
        SwitchListTile(
          key: const ValueKey('backup-reminder'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.backup_outlined),
          title: Text(tr('Remind me to back up')),
          subtitle: Text(tr('A card on Home when it has been two weeks.')),
          value: preferences.backupReminder,
          onChanged: (value) =>
              changePreferences(ref, (p) => p.copyWith(backupReminder: value)),
        ),
        ListTile(
          key: const ValueKey('open-backup'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.save_alt),
          title: Text(tr('Backup & export')),
          subtitle: Text(tr('Keep your data safe')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.backup),
        ),
        ListTile(
          key: const ValueKey('erase-all'),
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.delete_forever_outlined,
            color: theme.colorScheme.error,
          ),
          title: Text(
            tr('Delete all data'),
            style: TextStyle(color: theme.colorScheme.error),
          ),
          subtitle: Text(tr('Start again, empty, like a new install.')),
          onTap: () => _eraseAll(context, ref),
        ),
      ],
    );
  }
}

/// What the automatic backup does, and how it went last time.
class _AutoBackupNote extends StatelessWidget {
  const _AutoBackupNote({required this.status});

  final AutoBackupStatus? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final problem = status?.problem;
    final saved = status?.lastSaved;
    final text = problem != null
        ? tr('Could not save: {reason}', {
            'reason': switch (problem) {
              AutoBackupProblem.oldAndroid => tr('Needs Android 10 or newer.'),
              AutoBackupProblem.failed => tr(
                'The phone did not let the file be saved.',
              ),
            },
          })
        : saved != null
        ? tr('Saved {when}.', {
            'when': localizeDigits(DateFormat('d MMM, h:mm a').format(saved)),
          })
        : tr('Not saved yet. It saves when you leave the app.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(
            'A copy in Downloads/Hishab when you leave the app. It stays if the app is removed. The file is not locked.',
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text,
          key: const ValueKey('auto-backup-status'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: problem != null
                ? theme.colorScheme.error
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Turns the backup to Google Drive on (asking the person to sign in) or off.
Future<void> _toggleDrive(BuildContext context, WidgetRef ref, bool on) async {
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(driveBackupServiceProvider);
  try {
    if (on) {
      await service.turnOn(ref.read(clockProvider)());
    } else {
      await service.turnOff();
    }
  } on DriveException catch (error) {
    final text = driveProblemText(error.problem, error.detail);
    if (text != null) messenger.showError(text);
  }
}

/// What the backup to Google Drive does, and how it went last time.
class _DriveBackupNote extends StatelessWidget {
  const _DriveBackupNote({required this.status});

  final DriveBackupStatus? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final problem = status?.problem;
    final saved = status?.lastSaved;
    final email = status?.email;
    final enabled = status?.enabled ?? false;
    String? line;
    if (enabled) {
      line = problem != null
          ? driveProblemText(problem, status?.detail)
          : [
              if (email != null) tr('Signed in as {email}.', {'email': email}),
              if (saved != null)
                tr('Saved {when}.', {
                  'when': localizeDigits(
                    DateFormat('d MMM, h:mm a').format(saved),
                  ),
                })
              else
                tr('Not saved yet. It saves when you leave the app.'),
            ].join(' ');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(
            'A copy in your own Google Drive when you leave the app. Taka Gelo Koi sees only the file it makes.',
          ),
        ),
        if (line != null) ...[
          const SizedBox(height: 4),
          Text(
            line,
            key: const ValueKey('drive-backup-status'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: problem != null
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
