import 'package:hishab/features/settings/domain/app_features.dart';

/// The features of [on] that need [feature] to be on: turning [feature] off
/// turns these off too, so the person is told first.
Set<AppFeature> neededBy(AppFeature feature, Set<AppFeature> on) => {
  for (final other in on)
    if (other != feature && other.requires.contains(feature)) other,
};

/// The hand choices after [feature] is switched on. What it needs comes with
/// it by itself (see [featuresOf]). [inUse] is what has data in it.
FeatureOverrides turnedOn(
  FeatureOverrides overrides,
  AppFeature feature,
  FeatureMode mode, {
  Set<AppFeature> inUse = const {},
}) => overrides.set(feature, true, mode, inUse: inUse);

/// The hand choices after [feature] is switched off, with the features of [on]
/// that need it, which would bring it back otherwise.
FeatureOverrides turnedOff(
  FeatureOverrides overrides,
  AppFeature feature,
  FeatureMode mode,
  Set<AppFeature> on, {
  Set<AppFeature> inUse = const {},
}) {
  var next = overrides.set(feature, false, mode, inUse: inUse);
  for (final needy in neededBy(feature, on)) {
    next = next.set(needy, false, mode, inUse: inUse);
  }
  return next;
}

/// The features with a switch on the Modes page, group by group (the order of
/// [FeatureGroup]), and inside a group in the order of the registry. What is
/// always there has no switch.
Map<FeatureGroup, List<AppFeature>> switchesByGroup() => {
  for (final group in FeatureGroup.values)
    if (AppFeature.values.any((f) => f.switchable && f.group == group))
      group: [
        for (final feature in AppFeature.values)
          if (feature.switchable && feature.group == group) feature,
      ],
};
