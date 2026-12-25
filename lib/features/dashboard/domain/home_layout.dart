import 'package:hishab/features/settings/domain/app_features.dart';

/// The parts of Home the person can put away. The cards at the very top (the
/// total balance, what needs doing) and this month's summary always stay.
enum HomeSection {
  /// The row of quick buttons.
  shortcuts,

  /// The expenses written again and again, one tap each.
  quick,

  /// "Safe to spend today".
  safeToSpend,

  /// "How long your money lasts".
  moneyLasts,

  /// The loans, challenge, investments and festival cards.
  plans,

  /// The biggest spending categories.
  topSpending,

  /// The latest transactions.
  recent,

  /// The closed section with the streak, regret and insights.
  extras;

  /// The features behind the section. It is offered when one of them is on.
  Set<AppFeature> get features => switch (this) {
    shortcuts => {AppFeature.homeShortcuts},
    quick || safeToSpend || recent => {AppFeature.homeBasics},
    topSpending => {AppFeature.homeTopSpending},
    moneyLasts => {AppFeature.moneyLasts},
    plans => {
      AppFeature.loans,
      AppFeature.challenges,
      AppFeature.investments,
      AppFeature.goals,
    },
    extras => {AppFeature.badges, AppFeature.feelings, AppFeature.insights},
  };

  /// Whether the section only sums up entries, so it would stand empty before
  /// the first one.
  bool get needsEntries => switch (this) {
    topSpending || recent => true,
    _ => false,
  };

  /// Whether the mode offers the section, given the features that are [on].
  /// A section that is not offered is not on Home and not in the list of what
  /// Home can show.
  bool isOffered(Set<AppFeature> on) => features.any(on.contains);
}

/// The sections that were put away, from the saved text (names, comma
/// separated). Anything unknown is ignored.
Set<HomeSection> parseHiddenSections(String? saved) {
  final names = (saved ?? '').split(',');
  return {
    for (final section in HomeSection.values)
      if (names.contains(section.name)) section,
  };
}

String encodeHiddenSections(Set<HomeSection> hidden) => [
  for (final s in HomeSection.values)
    if (hidden.contains(s)) s.name,
].join(',');

/// [hidden] with [section] put away or brought back.
Set<HomeSection> withSectionHidden(
  Set<HomeSection> hidden,
  HomeSection section, {
  required bool away,
}) {
  final result = {...hidden};
  if (away) {
    result.add(section);
  } else {
    result.remove(section);
  }
  return result;
}
