import 'package:hishab/features/settings/domain/app_features.dart';

/// After this many entries Home offers, once, to look at the rest of the app.
const modeAskEntries = 20;

/// The saved flag that the offer was made. It is a choice of the person, so it
/// travels in a backup (a restore on a new phone does not ask again).
const modeAskedKey = 'mode_asked';

/// Whether Home offers, once, to show more of the app.
///
/// A new install starts in Simple. After some use (at least [modeAskEntries]
/// entries) Home asks once if the person wants more, with a way to say "Not
/// now" for good. It is not asked of a person who is not in Simple, who already
/// picked a feature by hand (they know where the switches are), or who was
/// asked before.
bool modeAskDue({
  required FeatureMode mode,
  required FeatureOverrides overrides,
  required int entryCount,
  required bool asked,
}) =>
    mode == FeatureMode.simple &&
    overrides.isEmpty &&
    entryCount >= modeAskEntries &&
    !asked;
