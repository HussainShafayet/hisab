import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/features/settings/domain/mode_ask.dart';
import 'package:hishab/features/settings/presentation/screens/settings_screen.dart';

/// On Home, once, after some use of Simple mode: "Want more?". *Take a look*
/// opens Settings > Modes and *Not now* puts the question away for good. The
/// switch and the three modes stay in Settings either way.
class ModeAskCard extends ConsumerWidget {
  const ModeAskCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSecondaryContainer;
    return Card(
      key: const ValueKey('mode-ask-card'),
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
                  child: Icon(Icons.tune, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Want more from Taka Gelo Koi?'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr(
                          'You have been writing for a while. There is more '
                          'in the app: bills, loans, goals and better reports. '
                          'Take a look?',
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
                    key: const ValueKey('mode-ask-no'),
                    onPressed: () => _markAsked(ref),
                    child: Text(tr('Not now')),
                  ),
                  FilledButton(
                    key: const ValueKey('mode-ask-yes'),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () {
                      final router = GoRouter.of(context);
                      _markAsked(ref);
                      router.push(
                        AppRoutes.settingsPage(SettingsPage.modes.name),
                      );
                    },
                    child: Text(tr('Take a look')),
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
      ref.read(appDatabaseProvider).settingsDao.put(modeAskedKey, 'true');
}
