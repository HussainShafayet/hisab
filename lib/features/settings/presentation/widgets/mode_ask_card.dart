import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/features/settings/domain/mode_ask.dart';
import 'package:hishab/features/settings/presentation/screens/settings_screen.dart';
import 'package:hishab/features/settings/presentation/widgets/offer_card.dart';

/// On Home, once, after some use of Simple mode: "Want more?". *Take a look*
/// opens Settings > Modes and *Not now* puts the question away for good. The
/// switch and the three modes stay in Settings either way.
class ModeAskCard extends ConsumerWidget {
  const ModeAskCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OfferCard(
      key: const ValueKey('mode-ask-card'),
      icon: Icons.tune,
      title: tr('Want more from Taka Gelo Koi?'),
      body: tr(
        'You have been writing for a while. There is more '
        'in the app: bills, loans, goals and better reports. '
        'Take a look?',
      ),
      noKey: const ValueKey('mode-ask-no'),
      yesKey: const ValueKey('mode-ask-yes'),
      noLabel: tr('Not now'),
      yesLabel: tr('Take a look'),
      onNo: () => _markAsked(ref),
      onYes: () {
        final router = GoRouter.of(context);
        _markAsked(ref);
        router.push(AppRoutes.settingsPage(SettingsPage.modes.name));
      },
    );
  }

  Future<void> _markAsked(WidgetRef ref) =>
      ref.read(appDatabaseProvider).settingsDao.put(modeAskedKey, 'true');
}
