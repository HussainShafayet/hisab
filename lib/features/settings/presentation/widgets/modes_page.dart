import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/feature_choices.dart';
import 'package:hishab/features/settings/presentation/feature_texts.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// Settings > Modes: how much of the app is offered. Three modes to pick from,
/// and under them a switch for every feature, for a person who wants a mode
/// with two or three things more (or less). A feature that has data is kept in
/// every mode and its switch is locked on.
class ModesPage extends ConsumerWidget {
  const ModesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final preferences = ref.watch(preferencesProvider);
    final on = ref.watch(featuresProvider);
    final inUse =
        ref.watch(featuresInUseProvider).value ?? const <AppFeature>{};
    final mode = preferences.featureMode;
    final overrides = preferences.featureOverrides;
    // What the mode would put away, but has data in it.
    final kept = [
      for (final feature in AppFeature.values)
        if (feature.switchable &&
            inUse.contains(feature) &&
            !mode.offers(feature.startsIn))
          featureTitle(feature),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            tr(
              'Choose how much of the app you want to see. Nothing you wrote '
              'is ever deleted, and you can change this any time.',
            ),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        for (final option in FeatureMode.values)
          _ModeCard(
            mode: option,
            selected: option == mode,
            onTap: () => _setMode(ref, option),
          ),
        if (kept.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              tr('Stays on because it has your data: {names}', {
                'names': kept.join(', '),
              }),
              key: const ValueKey('modes-kept'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (!overrides.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    plural(
                      overrides.length,
                      '1 feature changed by hand',
                      '{n} features changed by hand',
                    ),
                    key: const ValueKey('modes-changed'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                TextButton(
                  key: const ValueKey('modes-reset'),
                  onPressed: () => _setOverrides(ref, const FeatureOverrides()),
                  child: Text(tr('Use the mode only')),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 4),
          child: Text(
            tr('Pick features one by one'),
            style: theme.textTheme.titleMedium,
          ),
        ),
        Text(
          tr('Switch a single feature on or off, on top of the mode.'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        for (final entry in switchesByGroup().entries)
          _GroupCard(
            group: entry.key,
            features: entry.value,
            on: on,
            inUse: inUse,
            onChanged: (feature, value) =>
                _switch(context, ref, feature, value, on),
          ),
      ],
    );
  }

  Future<void> _setMode(WidgetRef ref, FeatureMode mode) => ref
      .read(settingsRepositoryProvider)
      .update((p) => p.copyWith(featureMode: mode));

  Future<void> _setOverrides(WidgetRef ref, FeatureOverrides overrides) => ref
      .read(settingsRepositoryProvider)
      .update((p) => p.copyWith(featureOverrides: overrides));

  /// Switches one feature. Switching one off that others need says so first.
  Future<void> _switch(
    BuildContext context,
    WidgetRef ref,
    AppFeature feature,
    bool value,
    Set<AppFeature> on,
  ) async {
    final preferences = ref.read(preferencesProvider);
    if (value) {
      await _setOverrides(
        ref,
        turnedOn(
          preferences.featureOverrides,
          feature,
          preferences.featureMode,
        ),
      );
      return;
    }
    final needy = neededBy(feature, on);
    if (needy.isNotEmpty) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(tr('Turn off {name}?', {'name': featureTitle(feature)})),
          content: Text(
            tr(
              '{others} needs it, so it is turned off too. What you saved '
              'stays saved.',
              {'others': needy.map(featureTitle).join(', ')},
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              key: const ValueKey('turn-off-confirm'),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(tr('Turn off')),
            ),
          ],
        ),
      );
      if (sure != true) return;
    }
    await _setOverrides(
      ref,
      turnedOff(
        preferences.featureOverrides,
        feature,
        preferences.featureMode,
        on,
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final FeatureMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Card(
        key: ValueKey('mode-${mode.name}'),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? scheme.primary : scheme.outline,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(modeTitle(mode), style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(modeLine(mode), style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 4),
                      Text(
                        modeAdds(mode),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.features,
    required this.on,
    required this.inUse,
    required this.onChanged,
  });

  final FeatureGroup group;
  final List<AppFeature> features;
  final Set<AppFeature> on;
  final Set<AppFeature> inUse;
  final void Function(AppFeature feature, bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text(
                  groupTitle(group),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              for (final feature in features)
                SwitchListTile(
                  key: ValueKey('feature-${feature.name}'),
                  title: Text(featureTitle(feature)),
                  subtitle: inUse.contains(feature)
                      ? Text(tr('Stays on because it has your data'))
                      : null,
                  value: on.contains(feature),
                  onChanged: inUse.contains(feature)
                      ? null
                      : (value) => onChanged(feature, value),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
