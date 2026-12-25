/// How much of the app is offered. Each mode holds everything of the one
/// before it. See `docs/specs/settings/feature-modes.md`.
enum FeatureMode {
  simple,
  medium,
  advanced;

  /// Whether a feature that starts in [startsIn] is part of this mode.
  bool offers(FeatureMode startsIn) => index >= startsIn.index;
}

/// Where a feature is found, which is also how the Modes page groups its
/// switches.
enum FeatureGroup {
  /// What is always there: it has no switch.
  core,
  money,
  plans,
  trips,
  faith,
  fun,
  entering,
  reports,
  home,
  tools,
  alerts,
}

/// A part of the app that a mode can offer or put away. One value for each row
/// of the table in the spec; a screen or a card that a mode can hide is tied to
/// one of these.
enum AppFeature {
  // What is always there (Simple, no switch).
  addBasics(FeatureGroup.core, FeatureMode.simple, switchable: false),
  accounts(FeatureGroup.core, FeatureMode.simple, switchable: false),
  categories(FeatureGroup.core, FeatureMode.simple, switchable: false),
  transactions(FeatureGroup.core, FeatureMode.simple, switchable: false),
  budget(FeatureGroup.core, FeatureMode.simple, switchable: false),
  reports(FeatureGroup.core, FeatureMode.simple, switchable: false),
  homeBasics(FeatureGroup.core, FeatureMode.simple, switchable: false),
  backup(FeatureGroup.core, FeatureMode.simple, switchable: false),
  settings(FeatureGroup.core, FeatureMode.simple, switchable: false),
  phoneShortcuts(FeatureGroup.core, FeatureMode.simple, switchable: false),

  // Medium.
  searchFilters(FeatureGroup.entering, FeatureMode.medium),
  smsPaste(FeatureGroup.entering, FeatureMode.medium),
  addSeveral(FeatureGroup.entering, FeatureMode.medium),
  splitEntry(FeatureGroup.entering, FeatureMode.medium),
  receipts(FeatureGroup.entering, FeatureMode.medium),
  csvImport(FeatureGroup.entering, FeatureMode.medium),
  recurring(FeatureGroup.plans, FeatureMode.medium),
  goals(FeatureGroup.plans, FeatureMode.medium),
  budgetExtras(FeatureGroup.plans, FeatureMode.medium),
  bazar(FeatureGroup.plans, FeatureMode.medium),
  loans(FeatureGroup.money, FeatureMode.medium),
  creditCards(FeatureGroup.money, FeatureMode.medium),
  zakat(FeatureGroup.faith, FeatureMode.medium),
  reportsExtras(FeatureGroup.reports, FeatureMode.medium),
  moneyLasts(FeatureGroup.home, FeatureMode.medium),
  homeShortcuts(FeatureGroup.home, FeatureMode.medium),
  homeTopSpending(FeatureGroup.home, FeatureMode.medium),
  reminders(FeatureGroup.alerts, FeatureMode.medium),

  // Advanced.
  dollars(FeatureGroup.money, FeatureMode.advanced),
  investments(FeatureGroup.money, FeatureMode.advanced),
  metals(FeatureGroup.money, FeatureMode.advanced),
  trips(FeatureGroup.trips, FeatureMode.advanced),
  splitBill(
    FeatureGroup.trips,
    FeatureMode.advanced,
    requires: {AppFeature.loans},
  ),
  bazarForm(
    FeatureGroup.plans,
    FeatureMode.advanced,
    requires: {AppFeature.bazar},
  ),
  feelings(FeatureGroup.fun, FeatureMode.advanced),
  insights(FeatureGroup.fun, FeatureMode.advanced),
  wrapped(FeatureGroup.fun, FeatureMode.advanced),
  challenges(FeatureGroup.fun, FeatureMode.advanced),
  badges(FeatureGroup.fun, FeatureMode.advanced),
  balanceAudit(FeatureGroup.tools, FeatureMode.advanced),
  dataCheck(FeatureGroup.tools, FeatureMode.advanced),
  bulkEdit(FeatureGroup.tools, FeatureMode.advanced),
  categoryTidy(FeatureGroup.tools, FeatureMode.advanced),
  csvTools(
    FeatureGroup.tools,
    FeatureMode.advanced,
    requires: {AppFeature.csvImport},
  );

  const AppFeature(
    this.group,
    this.startsIn, {
    this.switchable = true,
    this.requires = const {},
  });

  final FeatureGroup group;

  /// The lowest mode that has it.
  final FeatureMode startsIn;

  /// Whether the person can switch it off. What is always there cannot be.
  final bool switchable;

  /// What must be on when this is on (a split bill makes loans).
  final Set<AppFeature> requires;
}

/// The features the person switched on or off by hand, on top of a mode. It is
/// saved as `+name,-name` (sorted, so the same choices make the same text).
class FeatureOverrides {
  const FeatureOverrides([this.changes = const {}]);

  /// A saved text. Names that are not known (a newer version of the app made
  /// them) and anything that is not `+name` or `-name` are left out.
  factory FeatureOverrides.parse(String? saved) {
    final changes = <AppFeature, bool>{};
    for (final part in (saved ?? '').split(',')) {
      final text = part.trim();
      if (text.length < 2) continue;
      final on = text.startsWith('+');
      if (!on && !text.startsWith('-')) continue;
      final name = text.substring(1);
      for (final feature in AppFeature.values) {
        if (feature.name == name && feature.switchable) {
          changes[feature] = on;
        }
      }
    }
    return FeatureOverrides(Map.unmodifiable(changes));
  }

  /// True for a feature switched on by hand, false for one switched off.
  final Map<AppFeature, bool> changes;

  bool get isEmpty => changes.isEmpty;

  int get length => changes.length;

  /// With [feature] switched on or off by hand. Choosing what the [mode] gives
  /// anyway takes the choice away, so *2 changed* only counts real changes. A
  /// feature that has data ([inUse]) is on whatever the mode says, so that is
  /// what it gives: hiding it is a choice, and showing it again is not.
  FeatureOverrides set(
    AppFeature feature,
    bool on,
    FeatureMode mode, {
    Set<AppFeature> inUse = const {},
  }) {
    final next = {...changes};
    final given = mode.offers(feature.startsIn) || inUse.contains(feature);
    if (given == on) {
      next.remove(feature);
    } else {
      next[feature] = on;
    }
    return FeatureOverrides(Map.unmodifiable(next));
  }

  /// The text to save. Empty when there is no choice.
  String encode() {
    final names = [
      for (final entry in changes.entries)
        '${entry.value ? '+' : '-'}${entry.key.name}',
    ]..sort((a, b) => a.substring(1).compareTo(b.substring(1)));
    return names.join(',');
  }

  @override
  bool operator ==(Object other) =>
      other is FeatureOverrides && encode() == other.encode();

  @override
  int get hashCode => encode().hashCode;
}

/// The features that are on: the ones of the [mode], then what has data in it
/// ([inUse], so a due bill or a loan reminder is never hidden), then what the
/// person chose by hand ([overrides]), then whatever the features that are on
/// need. What is always there is always on.
Set<AppFeature> featuresOf({
  required FeatureMode mode,
  FeatureOverrides overrides = const FeatureOverrides(),
  Set<AppFeature> inUse = const {},
}) {
  final on = <AppFeature>{
    for (final feature in AppFeature.values)
      if (!feature.switchable || mode.offers(feature.startsIn)) feature,
    ...inUse,
  };
  for (final entry in overrides.changes.entries) {
    if (!entry.key.switchable) continue;
    if (entry.value) {
      on.add(entry.key);
    } else {
      on.remove(entry.key);
    }
  }
  // What a feature needs comes along, until nothing new is added.
  var grew = true;
  while (grew) {
    final before = on.length;
    for (final feature in [...on]) {
      on.addAll(feature.requires);
    }
    grew = on.length > before;
  }
  return on;
}

/// The mode saved as [name]. A phone that never saved one had the app before
/// modes, so a missing or unknown name means everything: [FeatureMode.advanced].
FeatureMode featureModeFromSaved(String? name) {
  for (final mode in FeatureMode.values) {
    if (mode.name == name) return mode;
  }
  return FeatureMode.advanced;
}
