import 'package:hishab/features/settings/domain/app_features.dart';

/// The saved record of the offers Home made and the person put away (see
/// [OfferHistory]). It is a choice of the person, so it travels in a backup.
const featureOffersKey = 'feature_offers';

/// How many entries the person has to have written before Home offers a feature.
const offerMinEntries = 10;

/// Offers read the entries of the last this many days.
const offerWindowDays = 120;

/// After "Not now" the same offer waits this long, then comes once more.
const offerWait = Duration(days: 30);

/// After any "Not now" no other offer comes for this long, so Home never
/// piles them up.
const offerGap = Duration(days: 7);

/// The features Home may offer, in the order they are tried.
const offerableFeatures = [
  AppFeature.loans,
  AppFeature.recurring,
  AppFeature.zakat,
  AppFeature.investments,
  AppFeature.metals,
];

/// One entry, as much of it as an offer reads. Nothing here leaves the phone.
class EntryHint {
  const EntryHint({
    required this.date,
    required this.amount,
    required this.categoryId,
    required this.note,
    required this.isExpense,
  });

  final DateTime date;
  final int amount;
  final int? categoryId;
  final String note;
  final bool isExpense;
}

/// What was said to the offers: for each feature the day of the last "Not now"
/// and how many times it was said. Saved as `loans=2026-12-25/1,...`.
class OfferHistory {
  const OfferHistory([this.dismissals = const {}]);

  /// A saved text. A name that is not known and a part that does not read are
  /// left out.
  factory OfferHistory.parse(String? saved) {
    final map = <AppFeature, ({DateTime on, int count})>{};
    for (final part in (saved ?? '').split(',')) {
      final pair = part.trim().split('=');
      if (pair.length != 2) continue;
      final rest = pair[1].split('/');
      if (rest.length != 2) continue;
      final on = DateTime.tryParse(rest[0]);
      final count = int.tryParse(rest[1]);
      if (on == null || count == null || count < 1) continue;
      for (final feature in AppFeature.values) {
        if (feature.name == pair[0]) map[feature] = (on: on, count: count);
      }
    }
    return OfferHistory(Map.unmodifiable(map));
  }

  final Map<AppFeature, ({DateTime on, int count})> dismissals;

  /// The text to save, sorted so the same history makes the same text.
  String encode() {
    final names = dismissals.keys.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return [
      for (final feature in names)
        '${feature.name}='
            '${_day(dismissals[feature]!.on)}/${dismissals[feature]!.count}',
    ].join(',');
  }

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// With one more "Not now" for [feature], said on [now].
  OfferHistory dismissed(AppFeature feature, DateTime now) {
    final before = dismissals[feature]?.count ?? 0;
    return OfferHistory(
      Map.unmodifiable({
        ...dismissals,
        feature: (
          on: DateTime(now.year, now.month, now.day),
          count: before + 1,
        ),
      }),
    );
  }

  /// The day of the latest "Not now" for any offer, if there was one.
  DateTime? get lastDismissal {
    DateTime? last;
    for (final entry in dismissals.values) {
      if (last == null || entry.on.isAfter(last)) last = entry.on;
    }
    return last;
  }

  /// Whether [feature] may be offered again: never after two "Not now", and
  /// not for [offerWait] after the first.
  bool mayOffer(AppFeature feature, DateTime now) {
    final said = dismissals[feature];
    if (said == null) return true;
    if (said.count >= 2) return false;
    return now.difference(said.on) >= offerWait;
  }
}

final _loansEnglish = RegExp(
  r'\b(dhar|baki|udhar|loan|loaned|lent|lend|borrow|borrowed)\b',
  caseSensitive: false,
);
const _loansBangla = ['ধার', 'বাকি', 'ঋণ', 'উধার'];

final _zakatEnglish = RegExp(r'\b(zakat|zakah|jakat)\b', caseSensitive: false);
const _zakatBangla = ['যাকাত'];

final _investEnglish = RegExp(
  r'\b(invest|invested|investment|dps|fdr|sanchaypatra|mutual fund|stocks?)\b',
  caseSensitive: false,
);
const _investBangla = ['বিনিয়োগ', 'ডিপিএস', 'এফডিআর', 'সঞ্চয়পত্র'];

final _metalsEnglish = RegExp(
  r'\b(gold|silver|sona|bhori|vori)\b',
  caseSensitive: false,
);
const _metalsBangla = ['সোনা', 'স্বর্ণ', 'রুপা', 'রূপা', 'ভরি'];

bool _mentions(String note, RegExp english, List<String> bangla) =>
    english.hasMatch(note) || bangla.any(note.contains);

int _count(List<EntryHint> entries, RegExp english, List<String> bangla) =>
    entries.where((e) => _mentions(e.note, english, bangla)).length;

/// Whether a bill that comes again shows in [entries]: the same amount (at
/// least ৳300) in the same category, once or twice a month, in three months. A
/// thing bought every day is not a bill.
bool _repeatsMonthly(List<EntryHint> entries) {
  final perMonth = <(int, int), Map<int, int>>{};
  for (final e in entries) {
    if (!e.isExpense || e.categoryId == null || e.amount < 30000) continue;
    final month = e.date.year * 12 + e.date.month;
    final months = perMonth.putIfAbsent((e.categoryId!, e.amount), () => {});
    months[month] = (months[month] ?? 0) + 1;
  }
  return perMonth.values.any(
    (months) => months.values.where((n) => n <= 2).length >= 3,
  );
}

/// Whether the entries show that the person may want [feature].
bool offerSignal(AppFeature feature, List<EntryHint> entries) =>
    switch (feature) {
      AppFeature.loans => _count(entries, _loansEnglish, _loansBangla) >= 2,
      AppFeature.recurring => _repeatsMonthly(entries),
      AppFeature.zakat => _count(entries, _zakatEnglish, _zakatBangla) >= 1,
      AppFeature.investments =>
        _count(entries, _investEnglish, _investBangla) >= 2,
      AppFeature.metals => _count(entries, _metalsEnglish, _metalsBangla) >= 1,
      _ => false,
    };

/// The one feature Home should offer now, or null.
///
/// A feature is offered when it is off, the person never chose for it by hand
/// ([overrides]), the entries of the last [offerWindowDays] days show a need
/// for it (see [offerSignal]), they have written at least [offerMinEntries]
/// entries, it was not put away too often (see [OfferHistory.mayOffer]) and no
/// offer was put away in the last [offerGap]. Reading the entries happens on
/// the phone and nothing is sent.
AppFeature? nextFeatureOffer({
  required Set<AppFeature> on,
  required FeatureOverrides overrides,
  required List<EntryHint> entries,
  required OfferHistory history,
  required DateTime now,
}) {
  final since = now.subtract(const Duration(days: offerWindowDays));
  final recent = [
    for (final entry in entries)
      if (!entry.date.isBefore(since)) entry,
  ];
  if (recent.length < offerMinEntries) return null;
  final last = history.lastDismissal;
  if (last != null && now.difference(last) < offerGap) return null;
  for (final feature in offerableFeatures) {
    if (on.contains(feature)) continue;
    if (overrides.changes.containsKey(feature)) continue;
    if (!history.mayOffer(feature, now)) continue;
    if (offerSignal(feature, recent)) return feature;
  }
  return null;
}
