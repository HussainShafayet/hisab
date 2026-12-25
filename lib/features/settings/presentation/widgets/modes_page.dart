import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/features/settings/data/settings_repository.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/feature_choices.dart';
import 'package:hishab/features/settings/presentation/feature_texts.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// Settings > Modes: how much of the app is offered. Three modes to pick from,
/// and under them a switch for every feature, for a person who wants a mode
/// with two or three things more (or less). A feature that has data is on in
/// every mode, but it can be hidden by hand: the switch asks first, and what
/// was saved stays saved.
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
    // What the mode would put away, but has data in it and so keeps.
    final kept = [
      for (final feature in AppFeature.values)
        if (feature.switchable &&
            inUse.contains(feature) &&
            on.contains(feature) &&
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
            changed: option == mode ? overrides.length : 0,
            onTap: () => _pickMode(context, ref, option, mode, on, inUse),
            onReset: () => _setOverrides(ref, const FeatureOverrides()),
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
                _switch(context, ref, feature, value, on, inUse),
          ),
      ],
    );
  }

  Future<void> _setMode(SettingsRepository repository, FeatureMode mode) =>
      repository.update((p) => p.copyWith(featureMode: mode));

  Future<void> _setOverrides(WidgetRef ref, FeatureOverrides overrides) => ref
      .read(settingsRepositoryProvider)
      .update((p) => p.copyWith(featureOverrides: overrides));

  /// Changes the mode at once and says what came or went, with an Undo.
  Future<void> _pickMode(
    BuildContext context,
    WidgetRef ref,
    FeatureMode option,
    FeatureMode current,
    Set<AppFeature> before,
    Set<AppFeature> inUse,
  ) async {
    if (option == current) return;
    final repository = ref.read(settingsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final after = featuresOf(
      mode: option,
      overrides: ref.read(preferencesProvider).featureOverrides,
      inUse: inUse,
    );
    final added = [
      for (final f in AppFeature.values)
        if (f.switchable && after.contains(f) && !before.contains(f)) f,
    ];
    final removed = [
      for (final f in AppFeature.values)
        if (f.switchable && before.contains(f) && !after.contains(f)) f,
    ];
    await _setMode(repository, option);
    final title = modeTitle(option);
    messenger.showMessage(
      added.isNotEmpty
          ? tr('{mode} is on. Added: {names}.', {
              'mode': title,
              'names': featureNames(added),
            })
          : removed.isNotEmpty
          ? tr('{mode} is on. Put away: {names}.', {
              'mode': title,
              'names': featureNames(removed),
            })
          : tr('{mode} is on.', {'mode': title}),
      action: SnackBarAction(
        label: tr('Undo'),
        onPressed: () => _setMode(repository, current),
      ),
    );
  }

  /// Switches one feature. Switching one off that has data, or that others
  /// need, says so first.
  Future<void> _switch(
    BuildContext context,
    WidgetRef ref,
    AppFeature feature,
    bool value,
    Set<AppFeature> on,
    Set<AppFeature> inUse,
  ) async {
    if (value) {
      await turnFeatureOn(ref, feature);
      return;
    }
    final needy = neededBy(feature, on);
    final hasData = inUse.contains(feature);
    if (needy.isNotEmpty || hasData) {
      final name = featureTitle(feature);
      final others = needy.map(featureTitle).join(', ');
      final note = hasData ? hideNote(feature) : '';
      final sure = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(
            hasData
                ? tr('Hide {name}?', {'name': name})
                : tr('Turn off {name}?', {'name': name}),
          ),
          content: Text(
            [
              if (hasData)
                tr(
                  '{name} leaves More and Home. What you saved stays saved, '
                  'and you can turn it on again any time.',
                  {'name': name},
                ),
              if (needy.isNotEmpty)
                hasData
                    ? tr('{others} needs it, so it is hidden too.', {
                        'others': others,
                      })
                    : tr(
                        '{others} needs it, so it is turned off too. What you '
                        'saved stays saved.',
                        {'others': others},
                      ),
              if (note.isNotEmpty) note,
            ].join(' '),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              key: const ValueKey('turn-off-confirm'),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(hasData ? tr('Hide') : tr('Turn off')),
            ),
          ],
        ),
      );
      if (sure != true) return;
    }
    final preferences = ref.read(preferencesProvider);
    await _setOverrides(
      ref,
      turnedOff(
        preferences.featureOverrides,
        feature,
        preferences.featureMode,
        on,
        inUse: inUse,
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.mode,
    required this.selected,
    required this.changed,
    required this.onTap,
    required this.onReset,
  });

  final FeatureMode mode;
  final bool selected;

  /// How many features were changed by hand on top of this mode (only for the
  /// one that is picked).
  final int changed;
  final VoidCallback onTap;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ArtCard(
        icon: switch (mode) {
          FeatureMode.simple => Icons.eco,
          FeatureMode.medium => Icons.sailing,
          FeatureMode.advanced => Icons.rocket_launch,
        },
        tone: switch (mode) {
          FeatureMode.simple => BadgeTone.green,
          FeatureMode.medium => BadgeTone.blue,
          FeatureMode.advanced => BadgeTone.purple,
        },
        key: ValueKey('mode-${mode.name}'),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.small,
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: Corners.small,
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
                          Text(
                            modeTitle(mode),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            modeLine(mode),
                            style: theme.textTheme.bodyMedium,
                          ),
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
            if (changed > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(52, 0, 8, 6),
                // A Wrap, not a Row: on a narrow phone with big letters the
                // button goes under the text instead of off the screen.
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      plural(
                        changed,
                        '1 feature changed by hand',
                        '{n} features changed by hand',
                      ),
                      key: const ValueKey('modes-changed'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('modes-reset'),
                      onPressed: onReset,
                      child: Text(tr('Use the mode only')),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A group of switches, folded: its name and how many of its features are on.
/// It opens to the switches, each with a line saying what it is.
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
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final count = features.where(on.contains).length;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: ValueKey('group-${group.name}'),
            title: Text(
              groupTitle(group),
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            subtitle: Text(
              tr('{on} of {total} on', {'on': count, 'total': features.length}),
              key: ValueKey('group-count-${group.name}'),
            ),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            children: [
              for (final feature in features)
                SwitchListTile(
                  key: ValueKey('feature-${feature.name}'),
                  title: Text(featureTitle(feature)),
                  isThreeLine: true,
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(featureHelp(feature)),
                      Text(
                        tr('Starts in {mode}', {
                          'mode': modeTitle(feature.startsIn),
                        }),
                        style: muted,
                      ),
                      if (inUse.contains(feature))
                        Text(
                          on.contains(feature)
                              ? tr('Has your data, so it is on')
                              : tr('Hidden. Your data is saved.'),
                          key: ValueKey('feature-data-${feature.name}'),
                          style: muted?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                  value: on.contains(feature),
                  onChanged: (value) => onChanged(feature, value),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
