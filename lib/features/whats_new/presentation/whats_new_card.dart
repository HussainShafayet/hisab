import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/app_info.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/features/whats_new/data/seen_version.dart';

final newsPendingProvider = StreamProvider<bool>(
  (ref) =>
      ref.watch(appDatabaseProvider).settingsDao.watchAll().map(newsPending),
);

/// On Home after an update: a way to what changed, until it is opened or put
/// away.
class WhatsNewCard extends ConsumerWidget {
  const WhatsNewCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(ref.watch(newsPendingProvider).value ?? false)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onPrimaryContainer;
    return ArtCard(
      icon: Icons.new_releases,
      key: const ValueKey('whats-new-card'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: theme.colorScheme.primaryContainer,

      child: ListTile(
        leading: Icon(Icons.new_releases_outlined, color: ink),
        textColor: ink,
        title: Text(tr('New in {version}', {'version': appVersion})),
        subtitle: Text(tr('See what changed')),
        trailing: IconButton(
          key: const ValueKey('whats-new-dismiss'),
          tooltip: tr('Put away'),
          color: ink,
          icon: const Icon(Icons.close),
          onPressed: () => markNewsSeen(ref.read(appDatabaseProvider)),
        ),
        onTap: () => context.push(AppRoutes.whatsNew),
      ),
    );
  }
}
