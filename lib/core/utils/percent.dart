import 'package:hishab/core/l10n/translator.dart';

/// `part` out of `whole` as a whole percent, rounded half up: `25%`. Anything
/// above zero but under half a percent shows as `<1%` so it is not mistaken
/// for nothing. A zero `whole` gives `0%`.
String formatPercent(int part, int whole) {
  if (whole <= 0 || part <= 0) return localizeDigits('0%');
  final percent = (part * 100 + whole ~/ 2) ~/ whole;
  return localizeDigits(percent == 0 ? '<1%' : '$percent%');
}

/// The share of each of [parts] in their sum as whole percents that add up to
/// exactly 100: each is rounded down, and what is left goes to the ones that
/// lost the most. A part above zero that comes to nothing shows as `<1%`.
List<String> percentShares(List<int> parts) {
  final whole = parts.fold<int>(0, (sum, part) => sum + part);
  if (whole <= 0) return [for (final _ in parts) localizeDigits('0%')];
  final shares = [for (final part in parts) part * 100 ~/ whole];
  final left = 100 - shares.fold<int>(0, (sum, share) => sum + share);
  final order = [for (var i = 0; i < parts.length; i++) i]
    ..sort((a, b) {
      final lost = (parts[b] * 100 % whole).compareTo(parts[a] * 100 % whole);
      return lost != 0 ? lost : a.compareTo(b);
    });
  for (final i in order.take(left)) {
    shares[i]++;
  }
  return [
    for (final (i, share) in shares.indexed)
      localizeDigits(share == 0 && parts[i] > 0 ? '<1%' : '$share%'),
  ];
}

/// The change from [previous] to [current] in whole percent, rounded half
/// away from zero, or null when [previous] is zero (there is nothing to
/// compare with).
int? percentChange({required int current, required int previous}) {
  if (previous == 0) return null;
  final change = (current - previous) * 100;
  final magnitude = (change.abs() * 2 + previous.abs()) ~/ (previous.abs() * 2);
  final negative = (change < 0) != (previous < 0);
  return negative ? -magnitude : magnitude;
}
