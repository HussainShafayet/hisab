import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/features/settings/data/feature_usage.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/feature_choices.dart';
import 'package:hishab/features/settings/domain/mode_ask.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/transactions/data/activity_queries.dart';

/// The features that have data now (see [FeatureUsage]). It follows the
/// database and only emits when the set changes.
final featuresInUseProvider = StreamProvider.autoDispose<Set<AppFeature>>((
  ref,
) async* {
  final usage = FeatureUsage(ref.watch(appDatabaseProvider));
  var last = await usage.inUse();
  yield last;
  await for (final _ in usage.changes()) {
    final next = await usage.inUse();
    if (!setEquals(next, last)) {
      last = next;
      yield next;
    }
  }
});

/// The features that are on: the mode, the choices made by hand, and what has
/// data in it (see [featuresOf]). Until it is known what has data, every
/// feature counts as on, so nothing in use is put away for a moment.
final featuresProvider = Provider<Set<AppFeature>>((ref) {
  final inUse = ref.watch(featuresInUseProvider).value;
  if (inUse == null) return {...AppFeature.values};
  final preferences = ref.watch(preferencesProvider);
  return featuresOf(
    mode: preferences.featureMode,
    overrides: preferences.featureOverrides,
    inUse: inUse,
  );
});

/// Whether one feature is on. A screen or a card asks this before it shows.
final featureOnProvider = Provider.family<bool, AppFeature>(
  (ref, feature) =>
      ref.watch(featuresProvider.select((on) => on.contains(feature))),
);

/// How many entries there are, to know when Home may offer more of the app.
final _entriesWrittenProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(dataChangesProvider);
  return ref
      .read(appDatabaseProvider)
      .entryCount(DateTime(2000), DateTime(2100));
});

/// Whether the offer was made (see [modeAskedKey]).
final _modeAskedProvider = StreamProvider.autoDispose<bool>(
  (ref) => ref
      .watch(appDatabaseProvider)
      .settingsDao
      .watchAll()
      .map((saved) => saved[modeAskedKey] == 'true'),
);

/// Whether Home should offer, once, to show more of the app (see
/// [modeAskDue]).
final modeAskDueProvider = Provider.autoDispose<bool>((ref) {
  final count = ref.watch(_entriesWrittenProvider).value;
  final asked = ref.watch(_modeAskedProvider).value;
  if (count == null || asked == null) return false;
  final preferences = ref.watch(preferencesProvider);
  return modeAskDue(
    mode: preferences.featureMode,
    overrides: preferences.featureOverrides,
    entryCount: count,
    asked: asked,
  );
});

/// Switches [feature] on by hand, on top of the mode. What it needs comes with
/// it (see [featuresOf]).
Future<void> turnFeatureOn(WidgetRef ref, AppFeature feature) {
  final preferences = ref.read(preferencesProvider);
  return ref
      .read(settingsRepositoryProvider)
      .update(
        (p) => p.copyWith(
          featureOverrides: turnedOn(
            p.featureOverrides,
            feature,
            preferences.featureMode,
            inUse: ref.read(featuresInUseProvider).value ?? const {},
          ),
        ),
      );
}
