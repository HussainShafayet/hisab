import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/features/accounts/domain/overdrawn.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/accounts/presentation/widgets/overdrawn_card.dart';
import 'package:hishab/features/backup/presentation/providers/backup_providers.dart';
import 'package:hishab/features/backup/presentation/widgets/backup_reminder_card.dart';
import 'package:hishab/features/backup/presentation/widgets/drive_ask_card.dart';
import 'package:hishab/features/recurring/presentation/providers/recurring_providers.dart';
import 'package:hishab/features/recurring/presentation/widgets/due_recurring_card.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/mode_ask_card.dart';
import 'package:hishab/features/settings/presentation/widgets/feature_offer_card.dart';

/// Whether the bar of things that need a look is open. Only while the app
/// runs: it starts closed again the next time.
final attentionOpenProvider = NotifierProvider<AttentionOpen, bool>(
  AttentionOpen.new,
);

class AttentionOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void open() => state = true;
}

/// What needs the person: an account below zero, a bill that is due, a backup
/// that is overdue, a first question about the Drive backup. One of them is shown as it is. More than one share a bar
/// that opens them, so they do not push the money off the screen.
class AttentionSection extends ConsumerWidget {
  const AttentionSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final low = overdrawnAccounts(
      ref.watch(accountsProvider(false)).value ?? const [],
    );
    final due = ref.watch(dueItemsProvider);
    final backup = ref.watch(backupDueProvider);
    final askDrive = ref.watch(driveAskDueProvider);
    final askMode = ref.watch(modeAskDueProvider);
    // One offer at a time: the feature the entries suggest comes before the
    // general question.
    final offer = ref.watch(featureOfferProvider);
    final quiet = ref.watch(offersQuietProvider);
    final waiting = <({String label, Widget card})>[
      if (low.isNotEmpty)
        (label: tr('Below zero'), card: const OverdrawnCard()),
      if (due.isNotEmpty)
        (label: tr('Due now'), card: const DueRecurringCard()),
      if (backup != null)
        (label: tr('Time to back up'), card: const BackupReminderCard()),
      if (askDrive) (label: tr('Back up to Drive'), card: const DriveAskCard()),
      if (offer != null)
        (label: tr('More features'), card: FeatureOfferCard(feature: offer))
      else if (askMode && !quiet)
        (label: tr('More features'), card: const ModeAskCard()),
    ];
    if (waiting.length < 2) {
      // Someone working on the one card (Add on a bill) keeps seeing it if
      // that brings a second warning: the bar then starts open.
      return Listener(
        onPointerDown: (_) => ref.read(attentionOpenProvider.notifier).open(),
        child: Column(children: [for (final item in waiting) item.card]),
      );
    }

    final open = ref.watch(attentionOpenProvider);
    return Column(
      children: [
        Card(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: const ValueKey('attention'),
            leading: Icon(
              Icons.warning_amber_rounded,
              color: context.financeColors.warning,
            ),
            title: Text(tr('{n} things need a look', {'n': waiting.length})),
            subtitle: open
                ? null
                : Text([for (final item in waiting) item.label].join(' · ')),
            trailing: Icon(open ? Icons.expand_less : Icons.expand_more),
            onTap: () => ref.read(attentionOpenProvider.notifier).toggle(),
          ),
        ),
        if (open)
          for (final item in waiting) item.card,
      ],
    );
  }
}
