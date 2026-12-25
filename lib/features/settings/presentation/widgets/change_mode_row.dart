import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/feature_texts.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/screens/settings_screen.dart';

/// A quiet row at the end of More and of "Choose what Home shows": *More
/// features: change mode*, which opens Settings > Modes. It is not shown in
/// Full, where there is nothing more to offer.
class ChangeModeRow extends ConsumerWidget {
  const ChangeModeRow({this.onBeforeOpen, super.key});

  /// Runs before the page opens (a sheet closes itself first).
  final VoidCallback? onBeforeOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(preferencesProvider.select((p) => p.featureMode));
    if (mode == FeatureMode.advanced) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: ListTile(
        leading: const IconBadge(Icons.tune, tone: BadgeTone.teal),
        title: Text(tr('More features: change mode')),
        subtitle: Text(tr('Now: {mode}', {'mode': modeTitle(mode)})),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          // The router is taken first: a sheet that closes itself takes its
          // own context with it.
          final router = GoRouter.of(context);
          onBeforeOpen?.call();
          router.push(AppRoutes.settingsPage(SettingsPage.modes.name));
        },
      ),
    );
  }
}
