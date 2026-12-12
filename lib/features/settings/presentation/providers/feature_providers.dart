import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/features/settings/data/feature_usage.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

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
